### The project is divided in two seprate parts for development:
#### 1. Tag: Auto-Loaded-LKM-on-boot-Setup:
This perticular setup is ment to load and debug a LKM which is loaded by init script. The lkm is compiled and placed in the initrd FS using the busy box build scripts.

    Steps to work with this setup after container setup completed:

    1. Modify the WS_kernel_module project.
    2. Build the project(optional)
    3. run build_busybox_rootfs.sh
    4. run qemu_gdb_session.sh
    5. Launch vs code debug session(launch.json task)

#### 2. commit: 2fe4a0a (runtime LKM loading and debugging)
This perticular setup allows a lkm to be build and loaded concurrently in a already running Qemu session.

***Note: For this setup makesure that the build scripts are rerun as platform is migrated here onwards***.

    Steps to work with this setup after container setup completed:
    
    1. Modify the WS_kernel_module project.
    2. run qemu_gdb_session.sh
    3. Launch vs code debug session(launch.json task)
    4. build WS_kernel_module(task: build-LKM-with-Debug).
    5. fetch/reload lkm with helper scripts in qemu session.
        1. mod-fetch : To fetch the module to qemu rfs
        2. mod-reload: To fetch+load fresh module from workspace.

