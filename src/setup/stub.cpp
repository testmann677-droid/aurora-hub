// Aurora Hub Setup — self-extracting stub (Win32 only, no Qt).
//
// The final `AuroraHub-Setup.exe` has this layout:
//
//     [ stub PE bytes ][ payload.zip bytes ][ "AURHSET1" (8 ASCII bytes) ][ uint64 LE zip size (8 bytes) ]
//
// On start the stub:
//   1. opens its own executable image and reads the 16-byte footer,
//   2. copies the appended zip range to %TEMP%\AuroraHubSetup-<pid>-<tick>\payload.zip,
//   3. extracts it there with %SystemRoot%\System32\tar.exe (PowerShell Expand-Archive fallback),
//   4. launches  <tmp>\app\aurora_hub.exe  --setup --payload "<tmp>\app"  (all own arguments forwarded),
//   5. waits for the installer to exit, removes the temp folder and returns the installer's exit code.
//
// The zip root folder is `app/`, so the installer executable is <tmp>\app\aurora_hub.exe.

#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif

#include <windows.h>

#include <cstdint>
#include <cstring>
#include <filesystem>
#include <string>
#include <system_error>
#include <vector>

namespace {

constexpr int kFooterSize = 16;
constexpr char kMagic[8] = { 'A', 'U', 'R', 'H', 'S', 'E', 'T', '1' };

struct ProcessResult {
    bool started = false;
    DWORD exitCode = 1;
    DWORD lastError = 0;
};

void showError(const std::wstring &message)
{
    MessageBoxW(nullptr, message.c_str(), L"Aurora Hub Setup", MB_OK | MB_ICONERROR | MB_SETFOREGROUND);
}

// Quotes one argument using the CommandLineToArgvW rules so paths with spaces and
// trailing backslashes survive CreateProcessW.
std::wstring quoteArg(const std::wstring &arg)
{
    if (arg.empty())
        return L"\"\"";
    if (arg.find_first_of(L" \t\n\v\"") == std::wstring::npos)
        return arg;

    std::wstring out;
    out.push_back(L'"');
    for (auto it = arg.begin(); ; ++it) {
        unsigned backslashes = 0;
        while (it != arg.end() && *it == L'\\') {
            ++it;
            ++backslashes;
        }
        if (it == arg.end()) {
            out.append(backslashes * 2, L'\\');
            break;
        }
        if (*it == L'"') {
            out.append(backslashes * 2 + 1, L'\\');
            out.push_back(L'"');
        } else {
            out.append(backslashes, L'\\');
            out.push_back(*it);
        }
    }
    out.push_back(L'"');
    return out;
}

// Returns everything on the process command line after the program name, verbatim.
std::wstring forwardedArguments()
{
    const wchar_t *cmd = GetCommandLineW();
    if (!cmd)
        return std::wstring();
    const wchar_t *p = cmd;
    while (*p == L' ' || *p == L'\t')
        ++p;
    if (*p == L'"') {
        ++p;
        while (*p && *p != L'"')
            ++p;
        if (*p == L'"')
            ++p;
    } else {
        while (*p && *p != L' ' && *p != L'\t')
            ++p;
    }
    while (*p == L' ' || *p == L'\t')
        ++p;
    return std::wstring(p);
}

bool fileExists(const std::wstring &path)
{
    const DWORD attrs = GetFileAttributesW(path.c_str());
    return attrs != INVALID_FILE_ATTRIBUTES && (attrs & FILE_ATTRIBUTE_DIRECTORY) == 0;
}

bool directoryExists(const std::wstring &path)
{
    const DWORD attrs = GetFileAttributesW(path.c_str());
    return attrs != INVALID_FILE_ATTRIBUTES && (attrs & FILE_ATTRIBUTE_DIRECTORY) != 0;
}

bool seekTo(HANDLE file, LONGLONG offset)
{
    LARGE_INTEGER li{};
    li.QuadPart = offset;
    return SetFilePointerEx(file, li, nullptr, FILE_BEGIN) != 0;
}

// Creates a directory and any missing parents. Returns false with *lastError set on failure.
bool ensureDirectory(const std::wstring &path, DWORD *lastError)
{
    if (CreateDirectoryW(path.c_str(), nullptr))
        return true;
    DWORD err = GetLastError();
    if (err == ERROR_ALREADY_EXISTS) {
        if (directoryExists(path))
            return true;
    }

    // Try to create the parent first (skip drive roots such as "C:\").
    const size_t pos = path.find_last_of(L"\\/");
    if (pos == std::wstring::npos || pos == 0) {
        if (lastError)
            *lastError = err;
        return false;
    }
    std::wstring parent = path.substr(0, pos);
    if (parent.size() == 2 && parent[1] == L':')
        parent += L"\\";
    if (!parent.empty() && parent != path) {
        DWORD parentErr = 0;
        if (!ensureDirectory(parent, &parentErr)) {
            if (lastError)
                *lastError = parentErr;
            return false;
        }
    }
    if (CreateDirectoryW(path.c_str(), nullptr))
        return true;
    err = GetLastError();
    if (err == ERROR_ALREADY_EXISTS && directoryExists(path))
        return true;
    if (lastError)
        *lastError = err;
    return false;
}

std::wstring systemDirectory()
{
    wchar_t buffer[MAX_PATH + 1];
    const UINT len = GetSystemDirectoryW(buffer, MAX_PATH);
    if (len == 0 || len >= MAX_PATH)
        return std::wstring();
    return std::wstring(buffer, len);
}

// Starts a process with CREATE_NO_WINDOW and waits for it to exit.
ProcessResult runAndWait(const std::wstring &application,
                         const std::wstring &commandLine,
                         const std::wstring &workingDir)
{
    ProcessResult result;
    STARTUPINFOW si{};
    si.cb = sizeof(STARTUPINFOW);
    PROCESS_INFORMATION pi{};

    std::vector<wchar_t> mutableCommand(commandLine.begin(), commandLine.end());
    mutableCommand.push_back(L'\0');

    const wchar_t *app = application.empty() ? nullptr : application.c_str();
    const wchar_t *dir = workingDir.empty() ? nullptr : workingDir.c_str();

    const BOOL ok = CreateProcessW(app, mutableCommand.data(), nullptr, nullptr, FALSE,
                                   CREATE_NO_WINDOW, nullptr, dir, &si, &pi);
    if (!ok) {
        result.lastError = GetLastError();
        return result;
    }

    result.started = true;
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 1;
    if (GetExitCodeProcess(pi.hProcess, &code))
        result.exitCode = code;
    else
        result.exitCode = 1;
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return result;
}

std::wstring powerShellQuote(const std::wstring &value)
{
    std::wstring out = L"'";
    for (wchar_t c : value) {
        if (c == L'\'')
            out += L"''";
        else
            out += c;
    }
    out += L'\'';
    return out;
}

// Copies [offset, offset + length) of `source` into a new file at `destPath`.
bool copyRangeToFile(HANDLE source, uint64_t offset, uint64_t length,
                     const std::wstring &destPath, DWORD *lastError)
{
    if (!seekTo(source, static_cast<LONGLONG>(offset))) {
        *lastError = GetLastError();
        return false;
    }

    HANDLE out = CreateFileW(destPath.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS,
                             FILE_ATTRIBUTE_NORMAL, nullptr);
    if (out == INVALID_HANDLE_VALUE) {
        *lastError = GetLastError();
        return false;
    }

    const size_t bufferSize = 1024 * 1024;
    std::vector<char> buffer(bufferSize);
    uint64_t remaining = length;
    bool ok = true;

    while (remaining > 0 && ok) {
        const DWORD want = static_cast<DWORD>(remaining < bufferSize ? remaining : bufferSize);
        DWORD got = 0;
        if (!ReadFile(source, buffer.data(), want, &got, nullptr) || got == 0) {
            *lastError = GetLastError();
            ok = false;
            break;
        }
        DWORD written = 0;
        while (written < got) {
            DWORD now = 0;
            if (!WriteFile(out, buffer.data() + written, got - written, &now, nullptr) || now == 0) {
                *lastError = GetLastError();
                ok = false;
                break;
            }
            written += now;
        }
        remaining -= got;
    }

    CloseHandle(out);
    return ok;
}

bool extractWithTar(const std::wstring &tarPath, const std::wstring &zipPath,
                    const std::wstring &destDir)
{
    if (!fileExists(tarPath))
        return false;
    std::wstring command = quoteArg(tarPath) + L" -xf " + quoteArg(zipPath) + L" -C " + quoteArg(destDir);
    const ProcessResult r = runAndWait(tarPath, command, destDir);
    return r.started && r.exitCode == 0;
}

bool extractWithPowerShell(const std::wstring &zipPath, const std::wstring &destDir)
{
    std::wstring psPath = systemDirectory();
    if (psPath.empty())
        return false;
    psPath += L"\\WindowsPowerShell\\v1.0\\powershell.exe";
    if (!fileExists(psPath))
        return false;

    const std::wstring command = quoteArg(psPath)
        + L" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command \"Expand-Archive -LiteralPath "
        + powerShellQuote(zipPath) + L" -DestinationPath " + powerShellQuote(destDir) + L" -Force\"";
    const ProcessResult r = runAndWait(psPath, command, destDir);
    return r.started && r.exitCode == 0;
}

void removeTempDirectory(const std::wstring &dir)
{
    const std::filesystem::path path(dir);
    for (int attempt = 0; attempt < 6; ++attempt) {
        if (attempt > 0)
            Sleep(400);
        std::error_code ec;
        std::filesystem::remove_all(path, ec);
        std::error_code existsError;
        if (ec.value() == 0 && !std::filesystem::exists(path, existsError))
            return;
    }
}

} // namespace

int WINAPI wWinMain(HINSTANCE hInstance, HINSTANCE hPrevious, PWSTR lpCommandLine, int nShow)
{
    (void)hInstance;
    (void)hPrevious;
    (void)lpCommandLine;
    (void)nShow;

    // ——— 1. Own executable path ———————————————————————————————————————————————
    std::vector<wchar_t> selfPath(32768);
    const DWORD selfLen = GetModuleFileNameW(nullptr, selfPath.data(), static_cast<DWORD>(selfPath.size()));
    if (selfLen == 0 || selfLen >= selfPath.size()) {
        showError(L"Aurora Hub Setup could not find its own file.");
        return 1;
    }
    const std::wstring selfFile(selfPath.data(), selfLen);

    HANDLE self = CreateFileW(selfFile.c_str(), GENERIC_READ,
                              FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
                              OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL | FILE_FLAG_SEQUENTIAL_SCAN, nullptr);
    if (self == INVALID_HANDLE_VALUE) {
        showError(L"Aurora Hub Setup could not open its own file.\n\nError "
                  + std::to_wstring(GetLastError()));
        return 1;
    }

    LARGE_INTEGER fileSize{};
    if (!GetFileSizeEx(self, &fileSize) || fileSize.QuadPart < kFooterSize) {
        CloseHandle(self);
        showError(L"This setup file is incomplete. Download AuroraHub-Setup.exe again.");
        return 1;
    }
    const LONGLONG totalSize = fileSize.QuadPart;

    // ——— 2. Footer: magic + zip size ——————————————————————————————————————————
    char footer[kFooterSize] = {};
    if (!seekTo(self, totalSize - kFooterSize)) {
        const DWORD err = GetLastError();
        CloseHandle(self);
        showError(L"This setup file is incomplete. Download AuroraHub-Setup.exe again.\n\nError "
                  + std::to_wstring(err));
        return 1;
    }
    DWORD footerRead = 0;
    if (!ReadFile(self, footer, kFooterSize, &footerRead, nullptr) || footerRead != kFooterSize
        || std::memcmp(footer, kMagic, 8) != 0) {
        CloseHandle(self);
        showError(L"This setup file is incomplete. Download AuroraHub-Setup.exe again.");
        return 1;
    }

    uint64_t zipSize = 0;
    for (int i = 0; i < 8; ++i)
        zipSize |= static_cast<uint64_t>(static_cast<unsigned char>(footer[8 + i])) << (8 * i);
    if (zipSize == 0 || zipSize > static_cast<uint64_t>(totalSize - kFooterSize)) {
        CloseHandle(self);
        showError(L"This setup file is incomplete. Download AuroraHub-Setup.exe again.");
        return 1;
    }
    const uint64_t zipOffset = static_cast<uint64_t>(totalSize - kFooterSize) - zipSize;

    // ——— 3. Temporary folder ——————————————————————————————————————————————————
    std::vector<wchar_t> tempBase(32768);
    const DWORD tempLen = GetTempPathW(static_cast<DWORD>(tempBase.size()), tempBase.data());
    if (tempLen == 0 || tempLen >= tempBase.size()) {
        CloseHandle(self);
        showError(L"Setup could not find the temporary folder.");
        return 1;
    }
    std::wstring tempRoot(tempBase.data(), tempLen);
    while (!tempRoot.empty() && (tempRoot.back() == L'\\' || tempRoot.back() == L'/'))
        tempRoot.pop_back();
    if (tempRoot.empty())
        tempRoot = L"C:\\Windows\\Temp";

    const std::wstring tempDir = tempRoot + L"\\AuroraHubSetup-"
        + std::to_wstring(GetCurrentProcessId()) + L"-" + std::to_wstring(GetTickCount64());

    DWORD dirError = 0;
    if (!ensureDirectory(tempDir, &dirError)) {
        CloseHandle(self);
        showError(L"Setup could not create a temporary folder.\n\n" + tempDir + L"\nError "
                  + std::to_wstring(dirError));
        return 1;
    }

    // ——— 4. Copy the appended zip out of the exe ——————————————————————————————
    const std::wstring zipPath = tempDir + L"\\payload.zip";
    DWORD copyError = 0;
    const bool copied = copyRangeToFile(self, zipOffset, zipSize, zipPath, &copyError);
    CloseHandle(self);
    if (!copied) {
        removeTempDirectory(tempDir);
        showError(L"Setup could not unpack its files.\n\nError " + std::to_wstring(copyError));
        return 1;
    }

    // ——— 5. Extract ————————————————————————————————————————————————————————————
    const std::wstring appDir = tempDir + L"\\app";
    const std::wstring appExe = appDir + L"\\aurora_hub.exe";

    const std::wstring tarPath = systemDirectory() + L"\\tar.exe";
    bool extracted = extractWithTar(tarPath, zipPath, tempDir) && fileExists(appExe);
    if (!extracted)
        extracted = extractWithPowerShell(zipPath, tempDir) && fileExists(appExe);
    if (!extracted) {
        removeTempDirectory(tempDir);
        showError(L"Setup could not unpack its files.\n\nDownload AuroraHub-Setup.exe again and try once more.");
        return 1;
    }

    // ——— 6. Launch the installer UI, forwarding all arguments ——————————————————
    const std::wstring rawArgs = forwardedArguments();
    std::wstring command = quoteArg(appExe) + L" --setup --payload " + quoteArg(appDir);
    if (!rawArgs.empty())
        command += L" " + rawArgs;

    const ProcessResult installer = runAndWait(appExe, command, appDir);
    if (!installer.started) {
        const DWORD err = installer.lastError;
        showError(L"Setup could not start the installer.\n\n" + appExe + L"\nError " + std::to_wstring(err));
        removeTempDirectory(tempDir);
        return 1;
    }

    // ——— 7. Clean up and return the installer's exit code ——————————————————————
    removeTempDirectory(tempDir);
    return static_cast<int>(installer.exitCode);
}
