// MegaGet - pobiera plik z publicznego folderu MEGA i od razu go odszyfrowuje (AES-CTR).
// Uzycie: MegaGet.exe <handle> <aes_hex> <nonce_hex> <rozmiar> <plik_docelowy> [--quiet]
// Zbudowane pod .NET Framework 4 (csc.exe z Windows).
using System;
using System.IO;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

class MegaGet
{
    const string FolderHandle = "Qms1jJoK";
    const string ApiUrl = "https://g.api.mega.co.nz/cs";
    const int Chunk = 16 * 16384; // 256 KB

    static bool quiet = false;

    static int Main(string[] args)
    {
        try
        {
            if (args.Length < 5)
            {
                Console.Error.WriteLine("Uzycie: MegaGet.exe <handle> <aes_hex> <nonce_hex> <rozmiar> <plik> [--quiet]");
                return 2;
            }
            string handle = args[0];
            byte[] key = HexToBytes(args[1]);
            byte[] nonce = HexToBytes(args[2]);
            long expected = long.Parse(args[3]);
            string dest = args[4];
            for (int i = 5; i < args.Length; i++)
                if (args[i] == "--quiet") quiet = true;

            if (key.Length != 16 || nonce.Length != 8)
            {
                Console.Error.WriteLine("Blad: zly klucz.");
                return 2;
            }

            ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072 | SecurityProtocolType.Tls11 | SecurityProtocolType.Tls;

            Exception last = null;
            for (int attempt = 1; attempt <= 3; attempt++)
            {
                try
                {
                    DownloadAndDecrypt(handle, key, nonce, expected, dest);
                    return 0;
                }
                catch (Exception ex)
                {
                    last = ex;
                    if (File.Exists(dest)) { try { File.Delete(dest); } catch { } }
                    if (File.Exists(dest + ".part")) { try { File.Delete(dest + ".part"); } catch { } }
                    if (!quiet) Console.Error.WriteLine("Proba " + attempt + " nieudana: " + ex.Message);
                    Thread.Sleep(2000);
                }
            }
            Console.Error.WriteLine("Blad pobierania: " + (last != null ? last.Message : "nieznany"));
            return 1;
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine("Blad: " + ex.Message);
            return 1;
        }
    }

    static byte[] HexToBytes(string s)
    {
        byte[] b = new byte[s.Length / 2];
        for (int i = 0; i < b.Length; i++)
            b[i] = Convert.ToByte(s.Substring(i * 2, 2), 16);
        return b;
    }

    static string ResolveUrl(string handle)
    {
        string body = "[{\"a\":\"g\",\"g\":1,\"n\":\"" + handle + "\"}]";
        byte[] data = Encoding.UTF8.GetBytes(body);
        long seq = DateTime.UtcNow.Ticks % 100000000;
        string url = ApiUrl + "?id=" + seq + "&n=" + FolderHandle;

        HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
        req.Method = "POST";
        req.ContentType = "application/json";
        req.UserAgent = "Mozilla/5.0";
        req.Timeout = 30000;
        req.ContentLength = data.Length;
        using (Stream s = req.GetRequestStream()) s.Write(data, 0, data.Length);
        string resp;
        using (HttpWebResponse r = (HttpWebResponse)req.GetResponse())
        using (StreamReader sr = new StreamReader(r.GetResponseStream(), Encoding.UTF8))
            resp = sr.ReadToEnd();

        int p = resp.IndexOf("\"g\":\"", StringComparison.Ordinal);
        if (p < 0)
            throw new Exception("MEGA nie zwrocila linku: " + resp.Substring(0, Math.Min(200, resp.Length)));
        p += 5;
        StringBuilder sb = new StringBuilder();
        for (int i = p; i < resp.Length; i++)
        {
            char c = resp[i];
            if (c == '"') break;
            if (c == '\\' && i + 1 < resp.Length) { i++; c = resp[i]; }
            sb.Append(c);
        }
        return sb.ToString();
    }

    static void DownloadAndDecrypt(string handle, byte[] key, byte[] nonce, long expected, string dest)
    {
        string url = ResolveUrl(handle);
        string dir = Path.GetDirectoryName(dest);
        if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir)) Directory.CreateDirectory(dir);
        string part = dest + ".part";

        using (Aes aes = Aes.Create())
        {
            aes.Mode = CipherMode.ECB;
            aes.Padding = PaddingMode.None;
            aes.Key = key;
            ICryptoTransform enc = aes.CreateEncryptor();

            HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
            req.UserAgent = "Mozilla/5.0";
            req.Timeout = 60000;
            req.ReadWriteTimeout = 120000;

            byte[] encBuf = new byte[Chunk];
            byte[] ksBuf = new byte[Chunk];
            byte[] ctrBuf = new byte[Chunk];
            byte[] outBuf = new byte[Chunk];
            long blockIndex = 0;
            long total = 0;
            int lastPercent = -1;

            using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
            using (Stream net = resp.GetResponseStream())
            using (FileStream fs = new FileStream(part, FileMode.Create, FileAccess.Write, FileShare.None, 1 << 20))
            {
                while (true)
                {
                    int have = 0;
                    while (have < Chunk)
                    {
                        int got = net.Read(encBuf, have, Chunk - have);
                        if (got <= 0) break;
                        have += got;
                    }
                    if (have == 0) break;

                    int blocks = (have + 15) / 16;
                    for (int b = 0; b < blocks; b++)
                    {
                        int o = b * 16;
                        Buffer.BlockCopy(nonce, 0, ctrBuf, o, 8);
                        long c = blockIndex + b;
                        ctrBuf[o + 8] = (byte)(c >> 56);
                        ctrBuf[o + 9] = (byte)(c >> 48);
                        ctrBuf[o + 10] = (byte)(c >> 40);
                        ctrBuf[o + 11] = (byte)(c >> 32);
                        ctrBuf[o + 12] = (byte)(c >> 24);
                        ctrBuf[o + 13] = (byte)(c >> 16);
                        ctrBuf[o + 14] = (byte)(c >> 8);
                        ctrBuf[o + 15] = (byte)c;
                    }
                    int full = blocks * 16;
                    int done = 0;
                    while (done < full)
                    {
                        int n = enc.TransformBlock(ctrBuf, done, full - done, ksBuf, done);
                        if (n <= 0) throw new Exception("Blad szyfrowania.");
                        done += n;
                    }
                    for (int i = 0; i < have; i++)
                        outBuf[i] = (byte)(encBuf[i] ^ ksBuf[i]);
                    fs.Write(outBuf, 0, have);

                    blockIndex += blocks;
                    total += have;
                    if (!quiet && expected > 0)
                    {
                        int pc = (int)(total * 100 / expected);
                        if (pc != lastPercent)
                        {
                            lastPercent = pc;
                            Console.Write("\rPolski dubbing (AI): " + pc + "%   ");
                        }
                    }
                }
                fs.Flush();
            }

            if (expected > 0 && total != expected)
                throw new Exception("Zly rozmiar pliku: " + total + " zamiast " + expected);

            if (File.Exists(dest)) File.Delete(dest);
            File.Move(part, dest);
            if (!quiet) Console.WriteLine("\rPolski dubbing (AI): pobrano.          ");
        }
    }
}
