// DSH root terminal acceptance over the official DshClient carrier.
//
// Provide exactly one credential source in the environment; it is never placed
// in argv or logs:
//   DSH_SMOKE_BASE_URL='dsh web: http://127.0.0.1:3080/?token=<launch-token>'
// or
//   DSH_SMOKE_BASE_URL=http://127.0.0.1:3080 DSH_SMOKE_TOKEN=<launch-token>
// Then run from the repository root:
//   dart --packages=app/.dart_tool/package_config.json run tooling/lab/dsh_terminal_probe.dart
// DSH_SMOKE_CWD optionally checks a newly created session's working directory.
//
// Exit code 0 requires uid probes 0/0/0, a unique file write/read/delete round
// trip, DNS lookup, terminal close and mux close. Temporary sessions created by
// this probe are deleted; existing sessions are left unchanged.
// Errors are sanitized; token, cookie and launch URL query are never printed.
import "dart:async";
import "dart:io";

import "dart:math";

import "package:dsh_client/dsh_client.dart";

const _timeout = Duration(seconds: 20);
const _commandTimeout = Duration(seconds: 15);

Future<void> main(List<String> arguments) async {
  if (arguments.isNotEmpty) {
    stderr.writeln(
      "usage: dart --packages=app/.dart_tool/package_config.json run tooling/lab/dsh_terminal_probe.dart",
    );
    exitCode = 64;
    return;
  }

  final launchUrl = Platform.environment["DSH_SMOKE_BASE_URL"];
  final token = Platform.environment["DSH_SMOKE_TOKEN"];
  if ((launchUrl == null || launchUrl.isEmpty) ==
      (token == null || token.isEmpty)) {
    stderr.writeln(
      "provide exactly one of DSH_SMOKE_BASE_URL or DSH_SMOKE_TOKEN",
    );
    exitCode = 64;
    return;
  }
  final requestedCwd = Platform.environment["DSH_SMOKE_CWD"];

  DshClient? client;
  TerminalAttachment? attachment;
  StreamSubscription<TerminalFrame>? frames;
  var sessionId = "";
  var createdSession = false;
  var temporarySessionDeleted = false;
  try {
    stdout.writeln("connect");
    client = launchUrl == null
        ? await DshClient.connect(
            baseUri: Uri.parse(Platform.environment["DSH_SMOKE_BASE_URL"]!),
            token: token,
          )
        : await DshClient.connect(launchUrl: launchUrl);

    stdout.writeln("select session");
    List<SessionSummary> existing = const [];
    if (requestedCwd == null || requestedCwd.isEmpty) {
      existing = await client.listSessions().timeout(_timeout);
    }
    if (requestedCwd != null && requestedCwd.isNotEmpty || existing.isEmpty) {
      final cwd = requestedCwd == null || requestedCwd.isEmpty
          ? "/root/workspace"
          : requestedCwd;
      sessionId = (await client.createSession(cwd: cwd).timeout(_timeout))
          .sessionId;
      createdSession = true;
      stdout.writeln("created session");
    } else {
      sessionId = existing.first.sessionId;
      stdout.writeln("using existing session");
    }

    stdout.writeln("terminal environment");
    final environment = await client
        .terminalEnvironment(sessionId)
        .timeout(_timeout);
    if (requestedCwd != null &&
        requestedCwd.isNotEmpty &&
        environment.cwd != requestedCwd) {
      throw StateError("terminal cwd mismatch");
    }

    stdout.writeln("create terminal");
    final terminalId = newTerminalId();
    await client
        .createTerminal(sessionId, id: terminalId, cols: 120, rows: 32)
        .timeout(_timeout);

    final output = StringBuffer();
    final snapshot = Completer<TerminalSnapshot>();
    var marker = "";
    var markerCompleter = Completer<String>();
    Object? streamFailure;
    late final StreamSubscription<TerminalFrame> subscription;
    void failStream(Object error) {
      if (streamFailure == null) streamFailure = error;
      if (!snapshot.isCompleted) snapshot.completeError(error);
      if (!markerCompleter.isCompleted) markerCompleter.completeError(error);
    }

    subscription = client
        .attachTerminal(sessionId, terminalId, environment: environment)
        .frames
        .listen(
          (frame) {
            if (frame is TerminalSnapshot && !snapshot.isCompleted) {
              snapshot.complete(frame);
            } else if (frame is TerminalOutput) {
              output.write(frame.data);
              if (marker.isNotEmpty &&
                  output.toString().contains(marker) &&
                  !markerCompleter.isCompleted) {
                markerCompleter.complete(output.toString());
              }
            }
          },
          onError: failStream,
          onDone: () => failStream(StateError("terminal attachment closed")),
        );
    frames = subscription;
    attachment = client.attachTerminal(
      sessionId,
      terminalId,
      environment: environment,
    );
    final initial = await snapshot.future.timeout(_commandTimeout);
    if (!initial.writable)
      throw StateError("terminal attachment is not writable");

    Future<String> run(String command, String expectedMarker) async {
      output.clear();
      marker = expectedMarker;
      markerCompleter = Completer<String>();
      final accepted = attachment!.write("$command\n");
      if (!accepted) throw StateError("terminal rejected input");
      final screen = await markerCompleter.future.timeout(_commandTimeout);
      marker = "";
      markerCompleter = Completer<String>()
        ..completeError(StateError("marker replaced before output"));
      return screen;
    }

    stdout.writeln("check uid");
    final uidScreen = await run(
      r'''printf 'UID:%s|%s|%s\n' "$(id -u)" "$(node -e 'process.stdout.write(String(process.getuid()))')" "$(python3 -c 'import os; print(os.getuid())')"; printf 'UID-%s:%s\n' EXIT "$?"''',
      "UID-EXIT:0",
    );
    if (!uidScreen.contains("UID:0|0|0"))
      throw StateError("root uid check failed");

    stdout.writeln("check file round trip");
    final random = Random.secure();
    final suffix = List.generate(
      8,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    final probePath = "/root/workspace/.dsh-root-smoke-$suffix.txt";
    final payload = "root-smoke-$suffix";
    final fileScreen = await run(
      "printf '%s\n' '$payload' > '$probePath' && printf 'FS-READ:%s\n' \"\$(cat '$probePath')\" && rm '$probePath' && if [ -e '$probePath' ]; then printf 'FS-%s:%s\n' EXIT 1; else printf 'FS-%s:%s\n' EXIT 0; fi",
      "FS-EXIT:0",
    );
    if (!fileScreen.contains("FS-READ:$payload"))
      throw StateError("file round trip failed");

    stdout.writeln("check DNS");
    final dnsScreen = await run(
      "node -e \"const dns=require('node:dns'); dns.lookup('example.com', (error) => console.log('DNS-%s:%s', 'EXIT', error ? 1 : 0))\"",
      "DNS-EXIT:0",
    );
    if (!dnsScreen.contains("DNS-EXIT:0")) throw StateError("DNS check failed");

    stdout.writeln("close terminal");
    await client.closeTerminal(sessionId, terminalId).timeout(_timeout);
    await attachment.close();
    attachment = null;
    await frames.cancel();
    frames = null;

    if (createdSession) {
      stdout.writeln("delete temporary session");
      if (!await client.supportsSessionDeletion())
        throw StateError("temporary session deletion unsupported");
      await client.deleteSessionPermanently(sessionId).timeout(_timeout);
      temporarySessionDeleted = true;
      createdSession = false;
    }

    stdout.writeln("ROOT TERMINAL SMOKE OK");
  } catch (error) {
    stderr.writeln("ROOT TERMINAL SMOKE FAILED: ${error.runtimeType}");
    exitCode = 1;
  } finally {
    try {
      await attachment?.close();
    } on Object {
      // The process result is already known; attachment teardown is best effort.
    }
    try {
      await frames?.cancel();
    } on Object {
      // The process result is already known; stream teardown is best effort.
    }
    try {
      await client?.close();
    } on Object {
      // The process result is already known; client teardown is best effort.
    }
    if (createdSession && !temporarySessionDeleted) {
      createdSession = false;
      try {
        if (await client!.supportsSessionDeletion()) {
          await client.deleteSessionPermanently(sessionId);
        }
      } on Object {
        // Cleanup failure must not hide the acceptance result.
      }
    }
  }
}
