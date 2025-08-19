## netshoot: um container multiferramenta para troubleshooting de rede em Docker e Kubernetes

```
                    dP            dP                           dP
                    88            88                           88
88d888b. .d8888b. d8888P .d8888b. 88d888b. .d8888b. .d8888b. d8888P
88'  `88 88ooood8   88   Y8ooooo. 88'  `88 88'  `88 88'  `88   88
88    88 88.  ...   88         88 88    88 88.  .88 88.  .88   88
dP    dP `88888P'   dP   `88888P' dP    dP `88888P' `88888P'   dP
```

**Propósito:** O troubleshooting de rede em Docker e Kubernetes pode ser complexo. Com o entendimento adequado de como funciona a rede do Docker e Kubernetes e o conjunto certo de ferramentas, você pode diagnosticar e resolver esses problemas de rede. O container `netshoot` possui um conjunto de ferramentas poderosas para troubleshooting de rede que podem ser usadas para solucionar problemas de rede do Docker. Junto com essas ferramentas vêm um conjunto de casos de uso que mostram como este container pode ser usado em cenários do mundo real.

**Namespaces de Rede:** Antes de começar a usar esta ferramenta, é importante abordar um tópico chave: **Namespaces de Rede**. Os namespaces de rede fornecem isolamento dos recursos do sistema associados à rede. O Docker usa namespaces de rede e outros tipos de namespaces (`pid`, `mount`, `user`...etc) para criar um ambiente isolado para cada container. Tudo, desde interfaces, rotas e IPs, está completamente isolado dentro do namespace de rede do container.

O Kubernetes também usa namespaces de rede. Os Kubelets criam um namespace de rede por pod onde todos os containers nesse pod compartilham o mesmo namespace de rede (eths, IP, sockets tcp...etc). Esta é uma diferença chave entre containers Docker e pods Kubernetes.

O interessante sobre namespaces é que você pode alternar entre eles. Você pode entrar no namespace de rede de um container diferente, realizar algum troubleshooting na pilha de rede dele com ferramentas que nem mesmo estão instaladas nesse container. Além disso, o `netshoot` pode ser usado para troubleshooting do próprio host usando o namespace de rede do host. Isso permite que você execute qualquer troubleshooting sem instalar novos pacotes diretamente no host ou no pacote da sua aplicação.

## Netshoot com Docker 

* **Namespace de Rede do Container:** Se você está tendo problemas de rede com o container da sua aplicação, você pode iniciar o `netshoot` com o namespace de rede desse container assim:

    `$ docker run -it --net container:<nome_do_container> nicolaka/netshoot`

* **Namespace de Rede do Host:** Se você acha que o problema de rede está no próprio host, você pode iniciar o `netshoot` com o namespace de rede do host:

    `$ docker run -it --net host nicolaka/netshoot`

* **Namespace de Rede da Rede:** Se você quer fazer troubleshooting de uma rede Docker, você pode entrar no namespace da rede usando `nsenter`. Isso é explicado na seção `nsenter` abaixo.

## Netshoot com Docker Compose

Você pode facilmente implantar o `netshoot` usando Docker Compose com algo assim:

```
version: "3.6"
services:
  tcpdump:
    image: nicolaka/netshoot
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

## Netshoot com Kubernetes

* se você quiser fazer debug usando um [ephemeral container](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/#ephemeral-container-example) em um pod existente:

    `$ kubectl debug meupod -it --image=nicolaka/netshoot`

* se você quiser criar um pod descartável para debugging.

    `$ kubectl run tmp-shell --rm -i --tty --image nicolaka/netshoot`

* se você quiser criar um container no namespace de rede do host.

    `$ kubectl run tmp-shell --rm -i --tty --overrides='{"spec": {"hostNetwork": true}}'  --image nicolaka/netshoot`

* se você quiser usar netshoot como um container sidecar para fazer troubleshooting do seu container de aplicação

 ```
    $ cat netshoot-sidecar.yaml
    apiVersion: apps/v1
    kind: Deployment
    metadata:
        name: nginx-netshoot
        labels:
            app: nginx-netshoot
    spec:
    replicas: 1
    selector:
        matchLabels:
            app: nginx-netshoot
    template:
        metadata:
        labels:
            app: nginx-netshoot
        spec:
            containers:
            - name: nginx
            image: nginx:1.14.2
            args: ["-c", "while true; do ping localhost; sleep 60;done"]

    $ kubectl apply -f netshoot-sidecar.yaml
      deployment.apps/nginx-netshoot created

    $ kubectl get pod
NAME                              READY   STATUS    RESTARTS   AGE
nginx-netshoot-7f9c6957f8-kr8q6   2/2     Running   0          4m27s

    $ kubectl exec -it nginx-netshoot-7f9c6957f8-kr8q6 -c netshoot -- /bin/zsh
                        dP            dP                           dP
                        88            88                           88
    88d888b. .d8888b. d8888P .d8888b. 88d888b. .d8888b. .d8888b. d8888P
    88'  `88 88ooood8   88   Y8ooooo. 88'  `88 88'  `88 88'  `88   88
    88    88 88.  ...   88         88 88    88 88.  .88 88.  .88   88
    dP    dP `88888P'   dP   `88888P' dP    dP `88888P' `88888P'   dP

    Bem-vindo ao Netshoot! (github.com/nicolaka/netshoot)


    nginx-netshoot-7f9c6957f8-kr8q6 $ 
 ```

## O plugin kubectl netshoot

Para facilitar o troubleshooting de problemas de rede no seu ambiente k8s, você pode aproveitar o [Plugin Kubectl Netshoot](https://github.com/nilic/kubectl-netshoot) (muito obrigado ao Nebojsa Ilic por criá-lo!). Usando este plugin kubectl, você pode facilmente criar containers `netshoot` efêmeros para fazer troubleshooting de pods existentes, controladores k8s ou nós de trabalho. Para instalar o plugin, siga [estes passos](https://github.com/nilic/kubectl-netshoot#installation).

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

Para fazer troubleshooting desses problemas, o `netshoot` inclui um conjunto de ferramentas poderosas como recomendado por este diagrama.

![](http://www.brendangregg.com/Perf/linux_observability_tools.png)

**Pacotes Incluídos:** Os seguintes pacotes e binários estão incluídos no `netshoot`:

    apache2-utils \
    bash \
    bind-tools \
    bird \
    bridge-utils \
    busybox-extras \
    conntrack-tools \
    curl \
    dhcping \
    drill \
    ethtool \
    file \
    fping \
    iftop \
    iperf \
    iperf3 \
    iproute2 \
    ipset \
    iptables \
    iptraf-ng \
    iputils \
    ipvsadm \
    httpie \
    jq \
    libc6-compat \
    liboping \
    ltrace \
    mtr \
    net-snmp-tools \
    netcat-openbsd \
    nftables \
    ngrep \
    nmap \
    nmap-nping \
    nmap-scripts \
    openssl \
    py3-pip \
    py3-setuptools \
    scapy \
    socat \
    speedtest-cli \
    openssh \
    oh-my-zsh \
    strace \
    tcpdump \
    tcptraceroute \
    trippy \
    tshark \
    util-linux \
    vim \
    git \
    zsh \
    websocat \
    swaks \
    perl-crypt-ssleay \
    perl-net-ssleay \
    kcat

Além disso, os seguintes binários estão incluídos:

    ctop
    calicoctl
    termshark
    grpcurl
    fortio

## **Casos de Uso de Exemplo**

### iperf

Propósito: testar performance de rede entre dois containers/hosts.

Exemplo:

```
$ docker network create -d bridge perf-test
$ docker run -d --rm --net perf-test --name perf-test-a nicolaka/netshoot iperf -s -p 9999
$ docker run -it --rm --net perf-test --name perf-test-b nicolaka/netshoot iperf -c perf-test-a -p 9999
```

### tcpdump

**tcpdump** é um analisador de pacotes poderoso e comum que roda na linha de comando. Ele permite ao usuário exibir pacotes TCP/IP e outros sendo transmitidos ou recebidos em uma interface de rede anexada.

```
$ docker run -it --net container:perf-test-a nicolaka/netshoot
/ # tcpdump -i eth0 port 9999 -c 1 -Xvv
```

### netstat

Propósito: `netstat` é uma ferramenta útil para verificar sua configuração e atividade de rede.

```
$ docker run -it --net container:perf-test-a nicolaka/netshoot
/ # netstat -tulpn
```

### nmap

`nmap` ("Network Mapper") é uma ferramenta de código aberto para exploração de rede e auditoria de segurança. É muito útil para escanear e ver quais portas estão abertas entre um conjunto dado de hosts.

```
$ docker run -it --privileged nicolaka/netshoot nmap -p 12376-12390 -dd 172.31.24.25
```

### iftop

Propósito: iftop faz para uso de rede o que top faz para uso de CPU. Ele escuta o tráfego de rede em uma interface nomeada e exibe uma tabela do uso atual de largura de banda por pares de hosts.

```
$ docker run -it --net container:perf-test-a nicolaka/netshoot iftop -i eth0
```

### drill

Propósito: drill é uma ferramenta projetada para obter todos os tipos de informações do DNS.

```
$ docker run -it --net container:perf-test-a nicolaka/netshoot drill -V 5 perf-test-b
```

### netcat

Propósito: um utilitário Unix simples que lê e escreve dados através de conexões de rede, usando o protocolo TCP ou UDP. É útil para testar e fazer troubleshooting de conexões TCP/UDP. `netcat` pode ser usado para detectar se há uma regra de firewall bloqueando certas portas.

```
$ docker network create -d bridge my-br
$ docker run -d --rm --net my-br --name service-a nicolaka/netshoot nc -l 8080
$ docker run -it --rm --net my-br --name service-b nicolaka/netshoot nc -vz service-a 8080
```

### iproute2

Propósito: uma coleção de utilitários para controlar rede TCP/IP e controle de tráfego no Linux.

```
$ docker run -it --net host nicolaka/netshoot
/ # ip route show
/ # ip neigh show
```

### nsenter

Propósito: `nsenter` é uma ferramenta poderosa que permite entrar em qualquer namespace. `nsenter` está disponível dentro do `netshoot` mas requer que o `netshoot` seja executado como um container privilegiado. Além disso, você pode querer montar o diretório `/var/run/docker/netns` para poder entrar em qualquer namespace de rede incluindo redes bridge.

```
$ docker run -it --rm -v /var/run/docker/netns:/var/run/docker/netns --privileged=true nicolaka/netshoot
/ # cd /var/run/docker/netns/
/var/run/docker/netns # ls
/ # nsenter --net=/var/run/docker/netns/<namespace> sh
```

### CTOP

ctop é uma ferramenta gratuita de código aberto, simples e multiplataforma tipo top de linha de comando para monitorar métricas de container em tempo real. Permite obter uma visão geral das métricas sobre CPU, memória, rede, I/O para múltiplos containers e também suporta inspeção de um container específico.

```
$ docker run -it --rm -v /var/run/docker.sock:/var/run/docker.sock nicolaka/netshoot ctop
```

### Termshark

Termshark é uma interface de usuário de terminal para tshark. Permite ao usuário ler arquivos pcap ou farejar interfaces ao vivo com os filtros de exibição do Wireshark.

```
$ docker run --rm --cap-add=NET_ADMIN --cap-add=NET_RAW -it nicolaka/netshoot termshark -i eth0 icmp
$ docker run --rm --cap-add=NET_ADMIN --cap-add=NET_RAW -v /tmp/ipv4frags.pcap:/tmp/ipv4frags.pcap -it nicolaka/netshoot termshark -r /tmp/ipv4frags.pcap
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

## Contribuição

Sinta-se à vontade para contribuir com ferramentas de troubleshooting de rede e casos de uso abrindo PRs. Se você gostaria de adicionar qualquer pacote, siga estes passos:

* No PR, inclua alguma justificativa sobre por que esta ferramenta é útil para ser incluída no netshoot. 
     > Nota: Se a funcionalidade da ferramenta já é abordada por uma ferramenta existente, eu posso não aceitar o PR
* Altere o Dockerfile para incluir o novo pacote/ferramenta
* Se você está compilando a ferramenta do código fonte, certifique-se de aproveitar o processo de build multi-stage e atualize o script `build/fetch_binaries.sh` 
* Atualize a lista de pacotes incluídos do README E inclua uma seção sobre como usar a ferramenta
* Se a ferramenta que você está adicionando suporta multi-plataforma, certifique-se de destacar isso.
