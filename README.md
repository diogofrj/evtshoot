## evtshoot: um container multiferramenta para troubleshooting de rede em Docker e Kubernetes

```
 _____     _       _                 _
| ____|_ _| |_ ___| |__   ___   ___ | |_
|  _| \ \ / / __/ __| '_ \ / _ \ / _ \| __|
| |___ \ V /| |_\__ \ | | | (_) | (_) | |_
|_____| \_/  \__|___/_| |_|\___/ \___/ \__|
```

> `evtshoot` é um fork do [nicolaka/netshoot](https://github.com/nicolaka/netshoot) (Apache-2.0), mantido por [dfsrj](https://hub.docker.com/repository/docker/dfsrj/evtshoot/general) com ferramentas extras de troubleshooting de banco/mensageria (kcat, redis-cli, psql, sqlcmd) e builds internos em ACR.

**Propósito:** O troubleshooting de rede em Docker e Kubernetes pode ser complexo. Com o entendimento adequado de como funciona a rede do Docker e Kubernetes e o conjunto certo de ferramentas, você pode diagnosticar e resolver esses problemas de rede. O container `evtshoot` possui um conjunto de ferramentas poderosas para troubleshooting de rede que podem ser usadas para solucionar problemas de rede do Docker. Junto com essas ferramentas vêm um conjunto de casos de uso que mostram como este container pode ser usado em cenários do mundo real.

**Namespaces de Rede:** Antes de começar a usar esta ferramenta, é importante abordar um tópico chave: **Namespaces de Rede**. Os namespaces de rede fornecem isolamento dos recursos do sistema associados à rede. O Docker usa namespaces de rede e outros tipos de namespaces (`pid`, `mount`, `user`...etc) para criar um ambiente isolado para cada container. Tudo, desde interfaces, rotas e IPs, está completamente isolado dentro do namespace de rede do container.

O Kubernetes também usa namespaces de rede. Os Kubelets criam um namespace de rede por pod onde todos os containers nesse pod compartilham o mesmo namespace de rede (eths, IP, sockets tcp...etc). Esta é uma diferença chave entre containers Docker e pods Kubernetes.

O interessante sobre namespaces é que você pode alternar entre eles. Você pode entrar no namespace de rede de um container diferente, realizar algum troubleshooting na pilha de rede dele com ferramentas que nem mesmo estão instaladas nesse container. Além disso, o `evtshoot` pode ser usado para troubleshooting do próprio host usando o namespace de rede do host. Isso permite que você execute qualquer troubleshooting sem instalar novos pacotes diretamente no host ou no pacote da sua aplicação.

## evtshoot com Docker 

* **Namespace de Rede do Container:** Se você está tendo problemas de rede com o container da sua aplicação, você pode iniciar o `evtshoot` com o namespace de rede desse container assim:

    `$ docker run -it --net container:<nome_do_container> dfsrj/evtshoot`

* **Namespace de Rede do Host:** Se você acha que o problema de rede está no próprio host, você pode iniciar o `evtshoot` com o namespace de rede do host:

    `$ docker run -it --net host dfsrj/evtshoot`

* **Namespace de Rede da Rede:** Se você quer fazer troubleshooting de uma rede Docker, você pode entrar no namespace da rede usando `nsenter`. Isso é explicado na seção `nsenter` abaixo.

## evtshoot com Docker Compose

Você pode facilmente implantar o `evtshoot` usando Docker Compose com algo assim:

```
version: "3.6"
services:
  tcpdump:
    image: dfsrj/evtshoot
    depends_on:
      - nginx
    command: tcpdump -i eth0 -w /data/nginx.pcap
    network_mode: service:nginx
    volumes:
      - $PWD/data:/data

  nginx:
    image: nginx:alpine
    ports:
      - 80:80
```

## evtshoot com Kubernetes

* se você quiser fazer debug usando um [ephemeral container](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/#ephemeral-container-example) em um pod existente:

    `$ kubectl debug meupod -it --image=dfsrj/evtshoot`

* se você quiser criar um pod descartável para debugging.

    `$ kubectl run tmp-shell --rm -i --tty --image dfsrj/evtshoot`

* se você quiser criar um container no namespace de rede do host.

    `$ kubectl run tmp-shell --rm -i --tty --overrides='{"spec": {"hostNetwork": true}}'  --image dfsrj/evtshoot`

* se você quiser usar evtshoot como um container sidecar para fazer troubleshooting do seu container de aplicação

 ```
    $ cat evtshoot-sidecar.yaml
    apiVersion: apps/v1
    kind: Deployment
    metadata:
        name: nginx-evtshoot
        labels:
            app: nginx-evtshoot
    spec:
    replicas: 1
    selector:
        matchLabels:
            app: nginx-evtshoot
    template:
        metadata:
        labels:
            app: nginx-evtshoot
        spec:
            containers:
            - name: nginx
            image: nginx:1.14.2
            args: ["-c", "while true; do ping localhost; sleep 60;done"]

    $ kubectl apply -f evtshoot-sidecar.yaml
      deployment.apps/nginx-evtshoot created

    $ kubectl get pod
NAME                              READY   STATUS    RESTARTS   AGE
nginx-evtshoot-7f9c6957f8-kr8q6   2/2     Running   0          4m27s

    $ kubectl exec -it nginx-evtshoot-7f9c6957f8-kr8q6 -c evtshoot -- /bin/zsh
                        dP            dP                           dP
                        88            88                           88
    88d888b. .d8888b. d8888P .d8888b. 88d888b. .d8888b. .d8888b. d8888P
    88'  `88 88ooood8   88   Y8ooooo. 88'  `88 88'  `88 88'  `88   88
    88    88 88.  ...   88         88 88    88 88.  .88 88.  .88   88
    dP    dP `88888P'   dP   `88888P' dP    dP `88888P' `88888P'   dP

    Bem-vindo ao evtshoot! (github.com/dfsrj/evtshoot)


    nginx-evtshoot-7f9c6957f8-kr8q6 $ 
 ```

## O plugin kubectl netshoot

Para facilitar o troubleshooting de problemas de rede no seu ambiente k8s, você pode aproveitar o [Netshoot Kubectl Plugin](https://github.com/nilic/kubectl-netshoot) (muito obrigado ao Nebojsa Ilic por criá-lo!). Usando este plugin kubectl, você pode facilmente criar containers `evtshoot` efêmeros para fazer troubleshooting de pods existentes, controladores k8s ou nós de trabalho. Para instalar o plugin, siga [estes passos](https://github.com/nilic/kubectl-netshoot#installation).

Exemplo de Uso:

```
# criar um pod descartável para troubleshooting
kubectl netshoot run tmp-shell

# debug usando um ephemeral container em um pod existente
kubectl netshoot debug meu-pod-existente

# criar uma sessão de debug em um nó
kubectl netshoot debug node/meu-no
```

**Problemas de Rede** 

Muitos problemas de rede podem resultar em degradação de performance da aplicação. Alguns desses problemas podem estar relacionados à infraestrutura de rede subjacente (underlay). Outros podem estar relacionados à configuração incorreta no nível do host ou Docker. Vamos dar uma olhada nos problemas de rede comuns:

* latência
* roteamento 
* resolução DNS
* firewall 
* ARPs incompletos

Para fazer troubleshooting desses problemas, o `evtshoot` inclui um conjunto de ferramentas poderosas como recomendado por este diagrama.

![](http://www.brendangregg.com/Perf/linux_observability_tools.png)

**Pacotes Incluídos:** As seguintes ferramentas estão incluídas no `evtshoot`:

| Ferramenta | Categoria | Descrição |
|---|---|---|
| `kcat` | Banco de Dados / Mensageria | Cliente Kafka (produzir/consumir/inspecionar tópicos) |
| `redis-cli` | Banco de Dados / Mensageria | Cliente de linha de comando pra Redis |
| `psql` | Banco de Dados / Mensageria | Cliente de linha de comando pra PostgreSQL |
| `sqlcmd` | Banco de Dados / Mensageria | Cliente pra SQL Server, Azure SQL e RDS SQL Server |
| `vault` | Segurança | CLI do HashiCorp Vault (secrets, tokens, políticas) |
| `bind-tools` | Rede / DNS | `dig`, `nslookup` e outras ferramentas de DNS |
| `drill` | Rede / DNS | Ferramenta de consulta DNS alternativa ao `dig` |
| `net-snmp-tools` | Rede / DNS | Ferramentas de consulta SNMP |
| `dhcping` | Rede / DNS | Testa disponibilidade de servidor DHCP |
| `curl` | Rede / HTTP | Cliente HTTP/HTTPS de linha de comando |
| `httpie` | Rede / HTTP | Cliente HTTP mais amigável que `curl` |
| `websocat` | Rede / HTTP | Cliente/proxy de WebSocket via linha de comando |
| `grpcurl` | Rede / HTTP | Cliente gRPC estilo `curl` |
| `swaks` | Rede / HTTP | Testa e depura servidores SMTP |
| `iftop` | Rede / Performance | Monitor de banda de rede em tempo real, por conexão |
| `iperf` / `iperf3` | Rede / Performance | Benchmark de throughput de rede entre hosts |
| `mtr` | Rede / Performance | Combina `traceroute` e `ping` em tempo real |
| `fping` | Rede / Performance | `ping` em paralelo pra múltiplos hosts |
| `liboping` | Rede / Performance | Biblioteca/CLI pra ping ICMP |
| `speedtest-cli` | Rede / Performance | Testa velocidade de banda contra Speedtest.net |
| `fortio` | Rede / Performance | Load testing e medição de latência HTTP/gRPC |
| `tcptraceroute` | Rede / Performance | `traceroute` usando pacotes TCP |
| `trippy` | Rede / Performance | `traceroute`/`ping` interativo em modo texto |
| `iproute2` | Rede / Configuração | `ip`, `ss` e outras ferramentas modernas de rede |
| `iptables` / `nftables` | Rede / Configuração | Configuração de firewall/NAT no kernel Linux |
| `ipset` | Rede / Configuração | Gerencia conjuntos de IPs usados por `iptables` |
| `ipvsadm` | Rede / Configuração | Administra o balanceador de carga IPVS do kernel |
| `bridge-utils` | Rede / Configuração | Gerencia bridges de rede Linux |
| `bird` | Rede / Configuração | Daemon de roteamento (BGP/OSPF/RIP) |
| `ethtool` | Rede / Configuração | Consulta e configura interfaces de rede |
| `conntrack-tools` | Rede / Configuração | Inspeciona/gerencia a tabela de conexões do netfilter |
| `openssh` | Rede / Configuração | Cliente/servidor SSH |
| `openssl` | Rede / Configuração | Toolkit TLS/SSL e criptografia |
| `perl-crypt-ssleay` / `perl-net-ssleay` | Rede / Configuração | Bindings Perl pra SSL/TLS (usados por scripts de rede) |
| `netcat-openbsd` | Rede / Diagnóstico | Canivete suíço pra conexões TCP/UDP |
| `socat` | Rede / Diagnóstico | Relay bidirecional de dados entre sockets/arquivos |
| `ngrep` | Rede / Diagnóstico | `grep` pra tráfego de rede em tempo real |
| `tcpdump` | Rede / Diagnóstico | Captura e inspeciona pacotes de rede |
| `tshark` | Rede / Diagnóstico | Versão CLI do Wireshark |
| `termshark` | Rede / Diagnóstico | Interface TUI pro `tshark`, estilo Wireshark no terminal |
| `nmap` / `nmap-nping` / `nmap-scripts` | Rede / Diagnóstico | Scanner de portas e descoberta de rede |
| `iputils` | Rede / Diagnóstico | `ping`, `tracepath` e utilitários básicos de rede |
| `apache2-utils` | Rede / Diagnóstico | Inclui `ab`, benchmark HTTP simples |
| `strace` | Diagnóstico de Sistema | Rastreia chamadas de sistema de um processo |
| `ltrace` | Diagnóstico de Sistema | Rastreia chamadas de bibliotecas de um processo |
| `ctop` | Kubernetes / Container | Monitor de containers em tempo real, estilo `top` |
| `calicoctl` | Kubernetes / Container | CLI de administração do Calico CNI |
| `iptraf-ng` | Kubernetes / Container | Monitor de tráfego de rede por interface/porta |
| `jq` | Utilitários | Processa e filtra JSON via linha de comando |
| `scapy` | Utilitários | Biblioteca Python pra manipulação/criação de pacotes |
| `py3-pip` / `py3-setuptools` | Utilitários | Gerenciador de pacotes Python |
| `libc6-compat` | Utilitários | Camada de compatibilidade glibc no Alpine (musl) |
| `util-linux` | Utilitários | Conjunto padrão de utilitários Linux (`mount`, `lsblk` etc.) |
| `bash` / `zsh` / `oh-my-zsh` | Shell | Shells e framework de configuração `zsh` |
| `vim` | Shell | Editor de texto |
| `git` | Shell | Controle de versão |
| `trivy` | Segurança | Scanner de vulnerabilidades (CVEs) em imagens de container e filesystems |
| `grype` | Segurança | Scanner de vulnerabilidades (CVEs) em imagens de container e filesystems |

## **Casos de Uso de Exemplo**

### iperf

Propósito: testar performance de rede entre dois containers/hosts.

Exemplo:

```
$ docker network create -d bridge perf-test
$ docker run -d --rm --net perf-test --name perf-test-a dfsrj/evtshoot iperf -s -p 9999
$ docker run -it --rm --net perf-test --name perf-test-b dfsrj/evtshoot iperf -c perf-test-a -p 9999
```

### tcpdump

**tcpdump** é um analisador de pacotes poderoso e comum que roda na linha de comando. Ele permite ao usuário exibir pacotes TCP/IP e outros sendo transmitidos ou recebidos em uma interface de rede anexada.

```
$ docker run -it --net container:perf-test-a dfsrj/evtshoot
/ # tcpdump -i eth0 port 9999 -c 1 -Xvv
```

### netstat

Propósito: `netstat` é uma ferramenta útil para verificar sua configuração e atividade de rede.

```
$ docker run -it --net container:perf-test-a dfsrj/evtshoot
/ # netstat -tulpn
```

### nmap

`nmap` ("Network Mapper") é uma ferramenta de código aberto para exploração de rede e auditoria de segurança. É muito útil para escanear e ver quais portas estão abertas entre um conjunto dado de hosts.

```
$ docker run -it --privileged dfsrj/evtshoot nmap -p 12376-12390 -dd 172.31.24.25
```

### iftop

Propósito: iftop faz para uso de rede o que top faz para uso de CPU. Ele escuta o tráfego de rede em uma interface nomeada e exibe uma tabela do uso atual de largura de banda por pares de hosts.

```
$ docker run -it --net container:perf-test-a dfsrj/evtshoot iftop -i eth0
```

### drill

Propósito: drill é uma ferramenta projetada para obter todos os tipos de informações do DNS.

```
$ docker run -it --net container:perf-test-a dfsrj/evtshoot drill -V 5 perf-test-b
```

### netcat

Propósito: um utilitário Unix simples que lê e escreve dados através de conexões de rede, usando o protocolo TCP ou UDP. É útil para testar e fazer troubleshooting de conexões TCP/UDP. `netcat` pode ser usado para detectar se há uma regra de firewall bloqueando certas portas.

```
$ docker network create -d bridge my-br
$ docker run -d --rm --net my-br --name service-a dfsrj/evtshoot nc -l 8080
$ docker run -it --rm --net my-br --name service-b dfsrj/evtshoot nc -vz service-a 8080
```

### iproute2

Propósito: uma coleção de utilitários para controlar rede TCP/IP e controle de tráfego no Linux.

```
$ docker run -it --net host dfsrj/evtshoot
/ # ip route show
/ # ip neigh show
```

### nsenter

Propósito: `nsenter` é uma ferramenta poderosa que permite entrar em qualquer namespace. `nsenter` está disponível dentro do `evtshoot` mas requer que o `evtshoot` seja executado como um container privilegiado. Além disso, você pode querer montar o diretório `/var/run/docker/netns` para poder entrar em qualquer namespace de rede incluindo redes bridge.

```
$ docker run -it --rm -v /var/run/docker/netns:/var/run/docker/netns --privileged=true dfsrj/evtshoot
/ # cd /var/run/docker/netns/
/var/run/docker/netns # ls
/ # nsenter --net=/var/run/docker/netns/<namespace> sh
```

### CTOP

ctop é uma ferramenta gratuita de código aberto, simples e multiplataforma tipo top de linha de comando para monitorar métricas de container em tempo real. Permite obter uma visão geral das métricas sobre CPU, memória, rede, I/O para múltiplos containers e também suporta inspeção de um container específico.

```
$ docker run -it --rm -v /var/run/docker.sock:/var/run/docker.sock dfsrj/evtshoot ctop
```

### Termshark

Termshark é uma interface de usuário de terminal para tshark. Permite ao usuário ler arquivos pcap ou farejar interfaces ao vivo com os filtros de exibição do Wireshark.

```
$ docker run --rm --cap-add=NET_ADMIN --cap-add=NET_RAW -it dfsrj/evtshoot termshark -i eth0 icmp
$ docker run --rm --cap-add=NET_ADMIN --cap-add=NET_RAW -v /tmp/ipv4frags.pcap:/tmp/ipv4frags.pcap -it dfsrj/evtshoot termshark -r /tmp/ipv4frags.pcap
```

### Swaks

Swaks (Swiss Army Knife for SMTP) é uma ferramenta de teste SMTP com recursos, flexível, programável e orientada a transações. É gratuita para usar e licenciada sob a GNU GPLv2.

```
swaks --to usuario@exemplo.com \
  --from fred@exemplo.com --h-From: '"Fred Exemplo" <fred@exemplo.com>' \
  --auth CRAM-MD5 --auth-user eu@exemplo.com \
  --header-X-Test "email de teste" \
  --tls \
  --data "Corpo do exemplo"
```

### Grpcurl

grpcurl é uma ferramenta de linha de comando que permite interagir com servidores gRPC. É basicamente curl para servidores gRPC.

```
grpcurl grpc.servidor.com:443 meu.servidor.customizado.Service/Method
# sem TLS
grpcurl -plaintext grpc.servidor.com:80 meu.servidor.customizado.Service/Method
```

### Fortio

Fortio é uma biblioteca go rápida, pequena, reutilizável e incorporável, bem como uma ferramenta de linha de comando e processo de servidor, o servidor inclui uma interface web simples e API REST para acionar execução e ver representação gráfica dos resultados.

```
$ fortio load http://www.google.com
```

### kcat

kcat (anteriormente conhecido como kafkacat) é um utilitário de linha de comando genérico não-JVM producer e consumer para Apache Kafka, pense nele como um netcat para Kafka.

Exemplos de uso:

```
# Listar tópicos
$ kcat -b localhost:9092 -L

# Consumir mensagens de um tópico
$ kcat -b localhost:9092 -t meu-topico -C

# Produzir mensagens para um tópico
$ echo "minha mensagem" | kcat -b localhost:9092 -t meu-topico -P

# Consumir com offset específico
$ kcat -b localhost:9092 -t meu-topico -p 0 -o beginning -C
```

### Trivy / Grype

O `evtshoot` inclui os scanners de vulnerabilidade `trivy` e `grype` para permitir auditar imagens direto de dentro do container de troubleshooting, sem precisar instalar nada no host/nó.

```
# Escanear uma imagem remota
$ docker run --rm -v /var/run/docker.sock:/var/run/docker.sock dfsrj/evtshoot trivy image --severity HIGH,CRITICAL nginx:latest
$ docker run --rm -v /var/run/docker.sock:/var/run/docker.sock dfsrj/evtshoot grype nginx:latest

# Escanear o próprio filesystem de um pod/container (ex: rodando como sidecar/debug container no k8s)
$ kubectl debug -it pod/meu-pod --image=dfsrj/evtshoot --target=meu-pod -- trivy filesystem /
```

**Nota:** as bases de CVE (`trivy`/`grype` DB) são baixadas na primeira execução e requerem acesso à internet (ou um mirror interno). Ambos os binários são baixados do GitHub Releases oficial e verificados por checksum SHA-256 durante o build da imagem.

**Hardening de CVEs:** pacotes Alpine (`apk`) são mantidos 100% atualizados a cada build via `apk upgrade`. `ctop` e `termshark` vêm de projetos upstream sem releases recentes (releases de 2022), então seus binários pré-compilados oficiais carregam CVEs de um toolchain Go antigo. Por isso o `evtshoot` **compila essas duas ferramentas a partir do código-fonte** (stage `gobuilder` no Dockerfile, script `build/build_go_tools.sh`) usando o Go atual e com `golang.org/x/net`, `x/crypto`, `x/sys`, `x/text` atualizados — isso sozinho reduziu os achados HIGH/CRITICAL de CVE nessas duas ferramentas em ~85% (`termshark`: 75→3, `ctop`: 67→15) comparado ao binário pré-compilado oficial.

**Risco aceito residual:** o restante dos achados vem de dependências profundas dessas duas ferramentas (`github.com/docker/docker` e `github.com/opencontainers/runc` no `ctop`; `spf13/viper`, `gin-gonic/gin`, `gcla/gowid` no `termshark`) cujas versões mais novas renomearam/moveram pacotes que o código dessas ferramentas importa diretamente — bump-las exigiria patchear código vendorizado de projetos de terceiros, não só o `go.mod`. `grpcurl` e `sqlcmd` são ativamente mantidos e usam a release mais recente disponível; seus achados vêm de deps transitivas ainda não corrigidas upstream. Todas essas são ferramentas de linha de comando local (não expõem serviço de rede dentro do container), o que reduz a superfície de exploração prática.

## Contribuição

Sinta-se à vontade para contribuir com ferramentas de troubleshooting de rede e casos de uso abrindo PRs. Se você gostaria de adicionar qualquer pacote, siga estes passos:

* No PR, inclua alguma justificativa sobre por que esta ferramenta é útil para ser incluída no evtshoot. 
     > Nota: Se a funcionalidade da ferramenta já é abordada por uma ferramenta existente, eu posso não aceitar o PR
* Altere o Dockerfile para incluir o novo pacote/ferramenta
* Se você está compilando a ferramenta do código fonte, certifique-se de aproveitar o processo de build multi-stage e atualize o script `build/fetch_binaries.sh` 
* Atualize a lista de pacotes incluídos do README E inclua uma seção sobre como usar a ferramenta
* Se a ferramenta que você está adicionando suporta multi-plataforma, certifique-se de destacar isso.
