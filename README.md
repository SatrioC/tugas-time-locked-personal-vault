# PersonalVault — Time-Locked Savings Vault

Vault penyimpanan ETH berbasis waktu. Deposit dana, dan dana tersebut tidak bisa diakses
sampai waktu unlock yang sudah ditentukan — dengan opsi untuk memperpanjang (tapi tidak
bisa memperpendek) waktu kunci.

## File

- `src/PersonalVault.sol` — kontrak utama
- `test/PersonalVault.t.sol` — 14 test (100% lulus)
- `script/DeployPersonalVault.s.sol` — script deploy (siap untuk Sepolia)
- `PersonalVault.abi.json` — ABI hasil kompilasi

## Cara Kompilasi & Test

### 1. Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

### 2. Clone & masuk ke folder proyek

```bash
git clone https://github.com/SatrioC/tugas-time-locked-personal-vault.git
cd tugas-time-locked-personal-vault
forge install
```

> **Catatan**: Submodule forge-std sudah terkonfigurasi di `.gitmodules`.
> Tidak perlu `forge init` lagi.

### 3. Kompilasi

```bash
forge build
```

### 4. Jalankan test

```bash
forge test -vv
```

Hasil: **14 test lulus** ✅

Rincian skenario yang diuji:
- Deploy dengan owner & unlock time yang benar
- Constructor gagal jika unlock time tidak di masa depan
- Deposit ETH → emit event `Deposit`, saldo bertambah
- Deposit via transfer ETH biasa (`receive()`) juga berfungsi
- Deposit & transfer ditolak untuk non-owner (revert `NotOwner`)
- Withdraw sebelum unlock → revert `FundsLocked`
- Withdraw oleh non-owner → revert `NotOwner`
- Extend lock → unlock time berubah
- Extend lock ke waktu lebih awal → revert `InvalidUnlockTime`
- Extend lock oleh non-owner → revert `NotOwner`
- After unlock → withdraw sukses, saldo pindah ke owner
- Withdraw saat saldo 0 → revert `NoBalance`
- View helper: `isUnlocked()`, `timeRemaining()`, `vaultBalance()`

### 5. Deploy ke Sepolia (opsional)

Butuh:
- RPC URL Sepolia (Alchemy, Infura, dll.)
- Private key wallet testnet (isi test ETH dari faucet)
- API key Etherscan (gratis di etherscan.io)

```bash
export SEPOLIA_RPC_URL="https://sepolia.infura.io/v3/API_KEY_ANDA"
export PRIVATE_KEY="0xPRIVATE_KEY_ANDA"
export ETHERSCAN_API_KEY="API_KEY_ETHERSCAN"

# opsional, nilai default:
export UNLOCK_MINUTES=5
export INITIAL_DEPOSIT_WEI=0

forge script script/DeployPersonalVault.s.sol:DeployPersonalVault \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## Catatan Desain

- **`deposit()` dan `receive()` keduanya `onlyOwner`** — sesuai spesifikasi tugas.
- Menambahkan dua custom error di luar spesifikasi (`NoBalance`, `TransferFailed`)
  karena kondisi withdraw membutuhkan penanganan saldo 0 dan `call{value: amount}("")`.
- Ada view helper: `isUnlocked()`, `timeRemaining()`, `vaultBalance()` — pure
  convenience, tidak mengubah state.
