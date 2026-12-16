flutter build web --no-web-resources-cdn -o build/w_main 2>&1 | tail -1
sed -i 's#<base href="/">#<base href="/w_main/">#' build/w_main/index.html
