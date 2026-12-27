app [main!] {
	pf: platform "https://git.example.org/acme/pfx/releases/download/0.1.0/6ELEWECd4np7xs4pF1M2Acyy9ZXcKsJN36LKrNFDuoBL.tar.zst",
	other: "https://git.example.org/acme/other/releases/download/1.0.0/4fuYsvs8fLQptnhMHwz9pYv7M1j3knJFyQSmR4o1aaUu.tar.zst",
	loop: "http://127.0.0.1:8000/acme/loop/releases/download/1.0.0/GTPH27GVhLxn3wU6m9FQUnH7FCRmhtceUkzV24KWAM4v.tar.zst",
	roc: "nightly-2026-10-14-38a3029",
}

main! = |_args| Ok({})
