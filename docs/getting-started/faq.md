---
icon: octicons/comment-discussion-24
---

# Frequently Asked Questions

!!! note

    The section will be updated as questions are asked.

???+ question "Does the finished template keep the HTTP proxy used during the build?"

    The guest proxy lasts only for the build. On Linux, Ansible passes it in the environment of
    each task and does not write it on the guest. On Windows, the build sets the WinHTTP proxy and a
    device-wide Windows proxy for Windows Update, and removes both before the virtual machine shuts
    down. See [Proxy](configure.md#proxy-optional).

???+ question "Why can't I build a Windows Desktop Professional template using the default evaluation mode?"

    The project defaults all builds of Windows Server and Windows Desktop editions to use evaluations
    (or Insider Preview). Unfortunately, Windows Desktop Professional Edition does not support evaluation mode.
    The ISO provided by the Microsoft Evaluation Center only provides support for Enterprise Edition.

    For Windows Desktop Professional Edition, set:

    ```hcl linenums="11"  hl_lines="1 5"
    vm_inst_os_eval      = true
    vm_inst_os_language  = "en-US"
    vm_inst_os_keyboard  = "en-US"
    vm_inst_os_image_pro = "Windows 11 Pro"
    vm_inst_os_key_pro   = <YourProductKey>
    vm_inst_os_image_ent = "Windows 11 Enterprise"
    vm_inst_os_key_ent   = "XXXXX-XXXXX-XXXXX-XXXXX-XXXXX"
    ```
