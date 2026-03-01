import argparse
import socket
import time
import sys

def ping_tcp_latency(host, port, count=10):
    print(f"\n[LATENCY TEST] Pinging {host}:{port} via TCP...")
    latencies = []
    
    for i in range(count):
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(2.0)
            
            start_time = time.time()
            sock.connect((host, port))
            end_time = time.time()
            
            latency = (end_time - start_time) * 1000
            latencies.append(latency)
            print(f"Reply from {host}:{port} time={latency:.2f}ms")
            
            sock.close()
            time.sleep(1)
        except socket.timeout:
            print(f"Request timed out to {host}:{port}")
        except Exception as e:
            print(f"Connection failed: {e}")
            
    if latencies:
        avg = sum(latencies) / len(latencies)
        print(f"--- {host} tcp ping statistics ---")
        print(f"{count} packets transmitted, {len(latencies)} received")
        print(f"Average latency: {avg:.2f}ms")
    else:
        print("[ERROR] 100% loss. Check Cisco ZBPF and AWS Security Groups.")

def simulate_throughput(host, port, data_size_mb=10):
    print(f"\n[THROUGHPUT TEST] Sending {data_size_mb}MB of raw data to {host}:{port}...")
    chunk_size = 1024 * 1024 # 1MB chunks
    data = b'x' * chunk_size
    
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(5.0)
        sock.connect((host, port))
        
        start_time = time.time()
        for i in range(data_size_mb):
            sock.sendall(data)
            print(f"Sent chunk {i+1}/{data_size_mb}...")
            
        # Wait for acknowledgment or close. In a real test to PostgreSQL, we'd send valid queries.
        # This is strictly a socket saturation test if the port allows raw ingest.
        sock.close()
        end_time = time.time()
        
        duration = end_time - start_time
        throughput = (data_size_mb * 8) / duration # Mbps
        print(f"\n[RESULT] Transferred {data_size_mb}MB in {duration:.2f} seconds.")
        print(f"[RESULT] Estimated bandwidth: {throughput:.2f} Mbps")
        
    except Exception as e:
         print(f"[ERROR] Throughput test failed: {e}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Hybrid Cloud Network Performance Tester")
    parser.add_argument("--host", required=True, help="Target IP Address (AWS EKS Node or Vagrant DB)")
    parser.add_argument("--port", type=int, default=5432, help="Target Port (e.g., 5432 for PostgreSQL)")
    parser.add_argument("--test", choices=['latency', 'throughput', 'all'], default='all')
    
    args = parser.parse_args()
    
    if args.test in ['latency', 'all']:
        ping_tcp_latency(args.host, args.port)
        
    if args.test in ['throughput', 'all']:
        simulate_throughput(args.host, args.port)
