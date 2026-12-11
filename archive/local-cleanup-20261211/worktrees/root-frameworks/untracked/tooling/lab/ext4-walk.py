#!/usr/bin/env python3
import struct, sys

class Ext4:
    def __init__(self, path):
        self.f = open(path, "rb")
        self.f.seek(1024)
        sb = self.f.read(1024)
        self.block_size = 1024 << struct.unpack("<I", sb[24:28])[0]
        self.inode_size = struct.unpack("<H", sb[88:90])[0]
        self.inodes_per_group = struct.unpack("<I", sb[40:44])[0]
        self.f.seek(self.block_size)
        gd = self.f.read(32)
        self.inode_table_blk = struct.unpack("<I", gd[8:12])[0]

    def read_inode(self, no):
        group = (no - 1) // self.inodes_per_group
        idx = (no - 1) % self.inodes_per_group
        gd_off = self.block_size + group * 32
        self.f.seek(gd_off)
        gd = self.f.read(32)
        table_blk = struct.unpack("<I", gd[8:12])[0]
        off = table_blk * self.block_size + idx * self.inode_size
        self.f.seek(off)
        inode = self.f.read(self.inode_size)
        mode = struct.unpack("<H", inode[:2])[0]
        size = struct.unpack("<I", inode[4:8])[0]
        return {"mode": mode, "size": size, "blocks_field": inode[40:100]}

    def extent_leaves(self, blocks_field):
        magic, entries, _, depth, _ = struct.unpack("<HHHHI", blocks_field[:12])
        leaves = []
        if magic != 0xf30a or entries == 0:
            return leaves
        if depth == 0:
            for i in range(entries):
                off = 12 + i * 12
                file_blk, length, leaf_hi, leaf_lo = struct.unpack("<IHHI", blocks_field[off:off+12])
                leaves.append((file_blk, leaf_lo | (leaf_hi << 32), length))
        elif depth > 0:
            for i in range(entries):
                off = 12 + i * 12
                file_blk, leaf_lo, leaf_hi = struct.unpack("<IIH", blocks_field[off:off+10])
                self.f.seek((leaf_lo | (leaf_hi << 32)) * self.block_size)
                sub = self.f.read(self.block_size)
                leaves.extend(self.extent_leaves(sub[:100]))
        return leaves

    def read_data(self, inode, length=None):
        size = inode["size"]
        if length is None:
            length = size
        out = b""
        for _, phys, ext_len in self.extent_leaves(inode["blocks_field"]):
            self.f.seek(phys * self.block_size)
            out += self.f.read(ext_len * self.block_size)
            if len(out) >= length:
                break
        return out[:length]

    def walk_dir(self, inode):
        data = self.read_data(inode)
        entries = []
        pos = 0
        while pos + 8 <= len(data):
            ino = struct.unpack("<I", data[pos:pos+4])[0]
            rec = struct.unpack("<H", data[pos+4:pos+6])[0]
            if rec == 0:
                break
            nl = data[pos+6]
            name = data[pos+8:pos+8+nl].decode("utf-8", errors="replace")
            if ino:
                entries.append((ino, data[pos+7], name))
            pos += rec
        return entries

    def lookup(self, base, path):
        cur = base
        for part in path.strip("/").split("/"):
            entries = self.walk_dir(self.read_inode(cur))
            hit = [e for e in entries if e[2] == part]
            if not hit:
                return None
            cur = hit[0][0]
        return cur

if __name__ == "__main__":
    img = Ext4(sys.argv[1])
    if sys.argv[2] == "walk":
        for e in img.walk_dir(img.read_inode(2)):
            print(e)
    elif sys.argv[2] == "read":
        no = img.lookup(2, sys.argv[3])
        if no is None:
            print("not found", sys.argv[3])
        else:
            inode = img.read_inode(no)
            print("inode", no, "mode", oct(inode["mode"]), "size", inode["size"])
            sys.stdout.buffer.write(img.read_data(inode))
