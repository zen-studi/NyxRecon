#!/bin/bash

########################################
#      NYXRECON VVIP ULTIMATE
########################################

banner(){
clear
echo "███╗   ██╗██╗   ██╗██╗  ██╗██████╗ ███████╗ ██████╗ ██████╗ ███╗   ██╗"
echo "████╗  ██║╚██╗ ██╔╝╚██╗██╔╝██╔══██╗██╔════╝██╔════╝██╔═══██╗████╗  ██║"
echo "██╔██╗ ██║ ╚████╔╝  ╚███╔╝ ██████╔╝█████╗  ██║     ██║   ██║██╔██╗ ██║"
echo "██║╚██╗██║  ╚██╔╝   ██╔██╗ ██╔══██╗██╔══╝  ██║     ██║   ██║██║╚██╗██║"
echo "██║ ╚████║   ██║   ██╔╝ ██╗██║  ██║███████╗╚██████╗╚██████╔╝██║ ╚████║"
echo "╚═╝  ╚═══╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝ ╚═════╝ ╚═════╝ ╚═╝  ╚═══╝"
echo "        NyxRecon – Silent Surface Intelligence"
echo ""
}

########################################
# HELP MENU
########################################
help_menu(){
echo "Usage:"
echo "bash nyxrecon.sh install"
echo "bash nyxrecon.sh scan target.com lite"
echo "bash nyxrecon.sh scan target.com full"
echo "bash nyxrecon.sh results"
exit
}

########################################
# INSTALL MODE
########################################
install_tools(){
banner
echo "[+] Installing dependencies..."

pkg update -y && pkg upgrade -y
pkg install -y git curl wget python golang

echo "[+] Installing Go Tools..."
tools=(
subfinder httpx naabu nuclei katana dalfox qsreplace
)

for tool in "${tools[@]}"; do
go install github.com/projectdiscovery/$tool@latest 2>/dev/null
done

go install github.com/tomnomnom/assetfinder@latest
go install github.com/tomnomnom/waybackurls@latest
go install github.com/lc/gau/v2/cmd/gau@latest
go install github.com/lc/subjs@latest

pip install uro sqlmap

echo 'export PATH=$PATH:$(go env GOPATH)/bin' >> ~/.bashrc
source ~/.bashrc

mkdir -p ~/NyxRecon/result
echo "[✔] Installation Complete"
}

########################################
# SCAN ENGINE
########################################
scan(){
domain=$1
mode=$2

if [ "$mode" == "full" ]; then
depth=3
rate=150
else
depth=1
rate=50
fi

cd ~/NyxRecon/result

echo "[1] Subdomain Enumeration"
subfinder -d $domain -silent > sub.txt
assetfinder --subs-only $domain >> sub.txt
sort -u sub.txt > subdomains.txt

echo "[2] Live Hosts"
cat subdomains.txt | httpx -silent > live.txt

echo "[3] URL Collection"
cat live.txt | gau >> urls.txt
cat live.txt | waybackurls >> urls.txt
katana -list live.txt -d $depth -silent >> urls.txt
sort -u urls.txt -o urls.txt

echo "[4] Parameters"
grep "=" urls.txt | uro > params.txt

echo "[5] JS Secrets"
grep "\.js" urls.txt > js.txt
cat js.txt | subjs > js_endpoints.txt
grep -Ei "api|token|key|secret" js_endpoints.txt > js_secrets.txt

echo "[6] Nuclei Scan"
nuclei -list live.txt -rate-limit $rate -severity medium,high,critical -silent > nuclei.txt

echo "[7] XSS Scan"
cat params.txt | qsreplace '"><svg/onload=alert(1)>' > xss_payload.txt
dalfox file xss_payload.txt --silent > xss.txt

echo "[8] SQLi Scan"
cat params.txt | head -n 20 > sqli.txt
sqlmap -m sqli.txt --batch --level=1 --risk=1 > sqli_result.txt

echo "[✔] Scan Completed"
}

########################################
# VIEW RESULTS GUIDE
########################################
results(){
banner
echo "📂 Hasil tersimpan di:"
echo "~/NyxRecon/result/"
echo ""
echo "Cara lihat hasil:"
echo "cat ~/NyxRecon/result/subdomains.txt"
echo "cat ~/NyxRecon/result/live.txt"
echo "cat ~/NyxRecon/result/nuclei.txt"
echo "cat ~/NyxRecon/result/xss.txt"
echo "cat ~/NyxRecon/result/sqli_result.txt"
}

########################################
# MAIN ROUTER
########################################
case "$1" in
install) install_tools ;;
scan) scan $2 $3 ;;
results) results ;;
*) help_menu ;;
esac
