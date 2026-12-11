#!/usr/bin/env python3
import struct, sys

def read_ext4_inode(path, inode_no):
    with open(path, "rb") as f:
        f.seek(1024)
        sb = f.read(1024)
        inodes_count, blocks_count, _, free_inodes, free_blocks, first_data_block, log_block_size = struct.unpack("<IIIIIII", sb[:28])
        block_size = 1024 << log_block_size
        inode_size = struct.unpack("<H", sb[88:90])[0]
        inodes_per_group = struct.unpack("<I", sb[40:44])[0]
        print("block_size", block_size, "inode_size", inode_size, "inodes_per_group", inodes_per_group, "first_data_block", first_data_block)
        group_desc_start = block_size
        with open(path, "rb") as f2:
            f2.seek(group_desc_start)
            gd = f2.read(64)
            inode_table_blk = struct.unpack("<I", gd[8:12])[0]
            print("inode_table_blk", inode_table_blk)
            inode_offset = inode_table_blk * block_size + (inode_no - 1) * inode_size
            f2.seek(inode_offset)
            inode = f2.read(inode_size)
            print("inode mode", oct(struct.unpack("<H", inode[:2])[0]))
            print("inode size", struct.unpack("<I", inode[4:8])[0])

if __name__ == "__main__":
    read_ext4_inode(sys.argv[1], int(sys.argv[2]))
