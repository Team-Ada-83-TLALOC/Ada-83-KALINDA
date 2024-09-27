sudo cset set --cpu 7 --cpu_exclusive --mem_exclusive kalinda_node
sudo cset proc --exec kalinda_node $1 ./systeme_linux_x86_64
sudo cset set --destroy kalinda_node
