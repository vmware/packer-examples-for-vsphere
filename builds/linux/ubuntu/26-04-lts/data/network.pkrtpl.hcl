  network:
    network:
      version: 2
      ethernets:
%{ if ip != null ~}
        ${device}:
          match:
            name: "en*"
          dhcp4: false
          addresses:
            - ${ip}/${netmask}
          routes:
            - to: default
              via: ${gateway}
          nameservers:
            addresses:
%{ for item in dns ~}
              - ${item}
%{ endfor ~}
%{ else ~}
        ${device}:
          match:
            name: "en*"
          dhcp4: true
          dhcp-identifier: mac
%{ endif ~}
