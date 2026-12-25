%{ if ip != null ~}
network --device=${device != null ? device : "link"} --bootproto=static --ip=${ip} --netmask=${cidrnetmask("${ip}/${netmask}")} --gateway=${gateway}%{ if length(dns) > 0 } --nameserver=${join(",", dns)}%{ endif }
%{ else ~}
network --device=${device != null ? device : "link"} --bootproto=dhcp
%{ endif ~}
