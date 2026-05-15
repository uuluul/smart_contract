
# Mythril 執行報告

## 環境限制：未完成執行

### 失敗原因

Mythril 第一次執行時需從 solc-bin.ethereum.org 下載對應版本的
Solidity 編譯器列表。當前執行環境的 DNS 設定無法解析此域名。

nslookup solc-bin.ethereum.org
*** 沒有記錄可供 solc-bin.ethereum.org 使用

此為當前環境的網路政策限制，非工具本身故障。

### 不影響 Demo 結論

本 Demo 已使用四個其他 SAST 工具達成完整偵測：

| 工具 		   | 偵測能力 | 漏洞 #6  |
|------------------|----------|----------|
| Slither 	   | 5/6      | ✗ 未偵測 |
| Aderyn 	   | 3/6      | ✗ 未偵測 |
| Solhint 	   | 1/6      | ✗ 未偵測 |
| forge build lint | 1/6      | ✗ 未偵測 |

**所有 SAST 工具皆未偵測到漏洞 #6（業務邏輯漏洞）。**

Mythril 即使成功執行，對漏洞 #6 的預期表現
仍與其他 SAST 工具一致——無法偵測。

唯有 Foundry Invariant Test 與人工分析能識別此類業務邏輯漏洞。

### 補充：環境依賴是工具的真實限制

此次經驗說明工具不僅有「能力上的盲點」，
還有「環境依賴」的實務限制：

1. Mythril 需連網下載編譯器
2. 企業網路常封鎖外部資源
3. 工具的選擇必須考慮部署環境


/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/eth/__init__.py:1: UserWarning: pkg_resources is deprecated as an API. See https://setuptools.pypa.io/en/latest/pkg_resources.html. The pkg_resources package is slated for removal as early as 2025-11-30. Refrain from using this package or pin to Setuptools<81.
  import pkg_resources
mythril.interfaces.cli [ERROR]: Traceback (most recent call last):
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connection.py", line 204, in _new_conn
    sock = connection.create_connection(
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/util/connection.py", line 60, in create_connection
    for res in socket.getaddrinfo(host, port, family, socket.SOCK_STREAM):
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.12/socket.py", line 978, in getaddrinfo
    for res in _socket.getaddrinfo(host, port, family, type, proto, flags):
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
socket.gaierror: [Errno -5] No address associated with hostname

The above exception was the direct cause of the following exception:

Traceback (most recent call last):
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connectionpool.py", line 788, in urlopen
    response = self._make_request(
               ^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connectionpool.py", line 488, in _make_request
    raise new_e
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connectionpool.py", line 464, in _make_request
    self._validate_conn(conn)
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connectionpool.py", line 1106, in _validate_conn
    conn.connect()
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connection.py", line 759, in connect
    self.sock = sock = self._new_conn()
                       ^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connection.py", line 211, in _new_conn
    raise NameResolutionError(self.host, self, e) from e
urllib3.exceptions.NameResolutionError: HTTPSConnection(host='solc-bin.ethereum.org', port=443): Failed to resolve 'solc-bin.ethereum.org' ([Errno -5] No address associated with hostname)

The above exception was the direct cause of the following exception:

Traceback (most recent call last):
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/adapters.py", line 645, in send
    resp = conn.urlopen(
           ^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/connectionpool.py", line 842, in urlopen
    retries = retries.increment(
              ^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/urllib3/util/retry.py", line 543, in increment
    raise MaxRetryError(_pool, url, reason) from reason  # type: ignore[arg-type]
    ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
urllib3.exceptions.MaxRetryError: HTTPSConnectionPool(host='solc-bin.ethereum.org', port=443): Max retries exceeded with url: /linux-amd64/list.json (Caused by NameResolutionError("HTTPSConnection(host='solc-bin.ethereum.org', port=443): Failed to resolve 'solc-bin.ethereum.org' ([Errno -5] No address associated with hostname)"))

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/mythril/interfaces/cli.py", line 967, in parse_args_and_execute
    disassembler = MythrilDisassembler(
                   ^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/mythril/mythril/mythril_disassembler.py", line 61, in __init__
    self.solc_binary = self._init_solc_binary(solc_version)
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/mythril/mythril/mythril_disassembler.py", line 93, in _init_solc_binary
    solc_binary = util.solc_exists(version)
                  ^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/mythril/ethereum/util.py", line 140, in solc_exists
    solcx.install_solc("v" + version)
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/solcx/install.py", line 441, in install_solc
    data = requests.get(BINARY_DOWNLOAD_BASE.format(_get_os_name(), "list.json"))
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/api.py", line 73, in get
    return request("get", url, params=params, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/api.py", line 59, in request
    return session.request(method=method, url=url, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/sessions.py", line 592, in request
    resp = self.send(prep, **send_kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/sessions.py", line 706, in send
    r = adapter.send(request, **kwargs)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/cvr_27_test/.local/share/pipx/venvs/mythril/lib/python3.12/site-packages/requests/adapters.py", line 678, in send
    raise ConnectionError(e, request=request)
requests.exceptions.ConnectionError: HTTPSConnectionPool(host='solc-bin.ethereum.org', port=443): Max retries exceeded with url: /linux-amd64/list.json (Caused by NameResolutionError("HTTPSConnection(host='solc-bin.ethereum.org', port=443): Failed to resolve 'solc-bin.ethereum.org' ([Errno -5] No address associated with hostname)"))

