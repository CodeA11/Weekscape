// Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
// The Weekscape app for Windows: one download that installs the parts you want.
// The free lock screen installs straight away. Paid parts open Gumroad to buy, then unlock with the licence key from the receipt.
// C# 5, .NET Framework 4.5 and Windows Forms only, so build.bat can build it with the compiler that comes with Windows.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Text.RegularExpressions;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Weekscape")]
[assembly: AssemblyDescription("Weekscape. Designed and made by Arham Shah.")]
[assembly: AssemblyCompany("Arham Shah")]
[assembly: AssemblyProduct("Weekscape")]
[assembly: AssemblyCopyright("© 2026 Arham Shah. Designed and made by Arham Shah.")]
[assembly: AssemblyVersion("1.0.0.0")]

namespace Weekscape
{
    public class Part
    {
        public string Key, Name, Blurb, Price, Gumroad, ProductId, WindowsZip, Picture;
        public bool Free, MacOnly;
    }

    public static class Store
    {
        // Where the files come from. The release workflow fills this in with the public repo's latest release.
        public const string ReleaseBase = "__RELEASE_BASE__";
        public const string BundleId = "IpR4QEc0j_qnilRMOaRMuQ==";
        public const string BundleUrl = "https://arhamster710.gumroad.com/l/vcdhb";
        public static readonly Part[] Parts = {
            new Part { Key = "wallpaper", Name = "Desktop wallpaper", Blurb = "Your iCloud week behind your windows, editable in place.", Price = "$4.99", Gumroad = "https://arhamster710.gumroad.com/l/imtea", ProductId = "H_9AAsbrfVe4tou6QEkYUQ==", MacOnly = true, Picture = "wallpaper.png" },
            new Part { Key = "screensaver", Name = "Screen saver", Blurb = "The floating clock with the date, in four colours.", Price = "$2.99", Gumroad = "https://arhamster710.gumroad.com/l/objimw", ProductId = "4sUdxfLlXQG4Kzv8EPBvlg==", WindowsZip = "Weekscape-Clock-Windows.zip", Picture = "screensaver.png" },
            new Part { Key = "widgets", Name = "Widgets", Blurb = "Clock, Up next, Today and This week on your desktop.", Price = "$2.99", Gumroad = "https://arhamster710.gumroad.com/l/ljmwoa", ProductId = "bA9A34HzSjfFlJktPW_0lQ==", WindowsZip = "Weekscape-Widgets-Windows.zip", Picture = "widgets.png" },
            new Part { Key = "lockscreen", Name = "Lock screen", Blurb = "48 pictures in four colours, and today's date every morning.", Price = "Free", Gumroad = "https://arhamster710.gumroad.com/l/lgtktx", ProductId = "QLbH87CXHcS3YvDZgEKMPQ==", WindowsZip = "Weekscape-Lockscreen.zip", Free = true, Picture = "lockscreen.png" },
        };

        const string KeyPath = @"Software\Weekscape\Licences";
        public static string SavedKey(string part)
        {
            try { using (RegistryKey k = Registry.CurrentUser.OpenSubKey(KeyPath)) return k == null ? null : k.GetValue(part) as string; } catch (Exception) { return null; }
        }
        public static void SaveKey(string part, string key)
        {
            try { using (RegistryKey k = Registry.CurrentUser.CreateSubKey(KeyPath)) k.SetValue(part, key); } catch (Exception) { }
        }

        // Checks a licence key with Gumroad. A key from the part itself or from the bundle unlocks it.
        public static bool Verify(Part p, string key, out string message)
        {
            key = (key ?? "").Trim();
            message = "";
            if (key.Length < 8) { message = "That doesn't look like a licence key. It's in your Gumroad receipt email."; return false; }
            foreach (string id in new[] { p.ProductId, BundleId })
            {
                string body;
                try
                {
                    ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072; // TLS 1.2
                    using (WebClient w = new WebClient())
                    {
                        w.Headers[HttpRequestHeader.ContentType] = "application/x-www-form-urlencoded";
                        body = w.UploadString("https://api.gumroad.com/v2/licenses/verify",
                            "product_id=" + Uri.EscapeDataString(id) + "&license_key=" + Uri.EscapeDataString(key) + "&increment_uses_count=false");
                    }
                }
                catch (WebException e)
                {
                    if (e.Response == null) { message = "Couldn't reach Gumroad. Check your internet connection and try again."; return false; }
                    continue; // 404 means the key isn't for this product; try the bundle
                }
                int j = Judge(body);
                if (j == 1) return true;
                if (j == -1) { message = "That purchase was refunded or disputed, so the key no longer works."; return false; }
            }
            message = "Gumroad doesn't know that key for " + p.Name.ToLowerInvariant() + " or the Weekscape set. Copy it again from your receipt.";
            return false;
        }

        // 1: a good key. -1: a key whose purchase was refunded, charged back or disputed. 0: not a good key.
        public static int Judge(string body)
        {
            if (!Regex.IsMatch(body ?? "", "\"success\"\\s*:\\s*true")) return 0;
            return Regex.IsMatch(body, "\"(refunded|chargebacked|disputed)\"\\s*:\\s*true") ? -1 : 1;
        }

        public static string Url(string file) { return ReleaseBase.TrimEnd('/') + "/" + file; }
        public static bool Ready { get { return ReleaseBase.StartsWith("https://"); } }
    }

    // ---------- One part on the screen ----------
    public class Card : Panel
    {
        public readonly Part Part;
        readonly Label status = new Label();
        readonly Button main = new Button(), key = new Button(), extra = new Button();
        readonly Image picture;
        readonly ProgressBar bar = new ProgressBar();

        public Card(Part p)
        {
            Part = p;
            Size = new Size(410, 300);
            BackColor = Color.FromArgb(24, 24, 28);
            DoubleBuffered = true;
            try { using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream(p.Picture)) if (s != null) picture = Image.FromStream(s); } catch (Exception) { }
            Style(main, true); Style(key, false); Style(extra, false);
            main.Location = new Point(18, 248); key.Location = new Point(190, 248); extra.Location = new Point(190, 248);
            main.Size = new Size(162, 36); key.Size = new Size(200, 36); extra.Size = new Size(200, 36);
            status.Location = new Point(18, 222); status.Size = new Size(380, 20); status.ForeColor = Color.FromArgb(175, 175, 182); status.Font = new Font("Segoe UI", 9f);
            bar.Location = new Point(18, 226); bar.Size = new Size(374, 8); bar.Visible = false;
            main.Click += delegate { Main(); };
            key.Click += delegate { AskKey(); };
            extra.Click += delegate { Extra(); };
            Controls.AddRange(new Control[] { status, main, key, extra, bar });
            Region = new Region(Round(new Rectangle(0, 0, Width, Height), 20));
            Refresh2();
        }

        static void Style(Button b, bool primary)
        {
            b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderSize = primary ? 0 : 1;
            b.FlatAppearance.BorderColor = Color.FromArgb(70, 70, 78);
            b.BackColor = primary ? Color.FromArgb(244, 244, 246) : Color.FromArgb(34, 34, 40);
            b.ForeColor = primary ? Color.Black : Color.White;
            b.Font = new Font("Segoe UI Semibold", 9.5f); b.Cursor = Cursors.Hand;
        }

        bool Unlocked { get { return Part.Free || Store.SavedKey(Part.Key) != null; } }

        void Refresh2()
        {
            key.Visible = false; extra.Visible = false; main.Enabled = true;
            if (Part.MacOnly)
            {
                main.Text = "Mac only"; main.Enabled = false;
                status.Text = "Get it on a Mac with the Weekscape app for Mac.";
                return;
            }
            if (!Unlocked)
            {
                main.Text = "Buy · " + Part.Price; key.Text = "I have a licence key"; key.Visible = true;
                status.Text = "Bought it? Enter the licence key from your Gumroad receipt.";
                return;
            }
            main.Text = Installed ? "Install again" : "Install";
            status.Text = Installed ? "Installed." : Part.Free ? "Free. Click Install." : "Unlocked. Click Install.";
            if (Part.Key == "lockscreen" && Installed) { extra.Text = "Today's date every morning"; extra.Visible = true; }
            if (Part.Key == "widgets" && Installed) { extra.Text = "Open widgets"; extra.Visible = true; }
            if (Part.Key == "screensaver" && Installed) { extra.Text = "Screen saver settings"; extra.Visible = true; }
        }

        public string Folder
        {
            get
            {
                if (Part.Key == "lockscreen") return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyPictures), "Weekscape Lock Screen");
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Weekscape", Part.Key);
            }
        }
        bool Installed { get { return Directory.Exists(Folder) && Directory.GetFiles(Folder, "*", SearchOption.AllDirectories).Length > 0; } }

        void Main()
        {
            if (!Unlocked) { Open(Part.Gumroad); return; }
            if (!Store.Ready) { status.Text = "Downloads open when Weekscape launches."; return; }
            string tmp = Path.Combine(Path.GetTempPath(), "weekscape-" + Guid.NewGuid().ToString("N") + ".zip");
            main.Enabled = false; key.Visible = false; extra.Visible = false; status.Visible = false; bar.Visible = true; bar.Value = 0; bar.BringToFront();
            ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072;
            WebClient w = new WebClient();
            w.DownloadProgressChanged += (s, e) => { bar.Value = Math.Max(0, Math.Min(100, e.ProgressPercentage)); };
            w.DownloadFileCompleted += (s, e) =>
            {
                w.Dispose(); bar.Visible = false; status.Visible = true;
                if (e.Error != null) { status.Text = "The download didn't finish. Check your connection and try again."; main.Enabled = true; return; }
                try { Install(tmp); Refresh2(); status.Text = "Installed."; Extra(); }
                catch (Exception ex) { status.Text = "Couldn't install: " + ex.Message; main.Enabled = true; }
                finally { try { File.Delete(tmp); } catch (Exception) { } }
            };
            w.DownloadFileAsync(new Uri(Store.Url(Part.WindowsZip)), tmp);
        }

        void Install(string zip)
        {
            if (Part.Key == "widgets") foreach (Process p in Process.GetProcessesByName("WeekscapeWidgets")) { try { p.Kill(); p.WaitForExit(3000); } catch (Exception) { } }
            if (Directory.Exists(Folder)) Directory.Delete(Folder, true);
            Directory.CreateDirectory(Folder);
            ZipFile.ExtractToDirectory(zip, Folder);
        }

        static string Find(string dir, string pattern)
        {
            string[] f = Directory.GetFiles(dir, pattern, SearchOption.AllDirectories);
            return f.Length > 0 ? f[0] : null;
        }

        void Extra()
        {
            try
            {
                if (Part.Key == "screensaver")
                {
                    string scr = Find(Folder, "*.scr");
                    if (scr != null) Process.Start("rundll32.exe", "desk.cpl,InstallScreenSaver \"" + scr + "\"");
                }
                else if (Part.Key == "widgets")
                {
                    string exe = Find(Folder, "WeekscapeWidgets.exe");
                    if (exe != null) Process.Start(exe);
                }
                else if (Part.Key == "lockscreen")
                {
                    string ps = Find(Folder, "set-windows-lockscreen.ps1");
                    if (ps != null && MessageBox.Show("Set today's date as your lock screen, and update it every morning?", "Weekscape lock screen", MessageBoxButtons.YesNo) == DialogResult.Yes)
                        Process.Start("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -File \"" + ps + "\" -Install -Colour Grey");
                    else Process.Start("explorer.exe", "\"" + Folder + "\"");
                }
            }
            catch (Exception ex) { status.Text = ex.Message; }
        }

        void AskKey()
        {
            using (Form f = new Form { Text = "Licence key · " + Part.Name, FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false, StartPosition = FormStartPosition.CenterParent, ClientSize = new Size(440, 160), Font = new Font("Segoe UI", 9f) })
            {
                Label l = new Label { Text = "Paste the licence key from your Gumroad receipt for " + Part.Name.ToLowerInvariant() + " or for the Weekscape set.", Location = new Point(16, 14), Size = new Size(410, 36) };
                TextBox t = new TextBox { Location = new Point(16, 56), Width = 408 };
                Label msg = new Label { Location = new Point(16, 84), Size = new Size(410, 34), ForeColor = Color.Firebrick };
                Button ok = new Button { Text = "Unlock", Location = new Point(268, 122), Width = 75 };
                Button cancel = new Button { Text = "Cancel", DialogResult = DialogResult.Cancel, Location = new Point(349, 122), Width = 75 };
                ok.Click += delegate
                {
                    ok.Enabled = false; f.Cursor = Cursors.WaitCursor; string m;
                    bool good = Store.Verify(Part, t.Text, out m);
                    f.Cursor = Cursors.Default; ok.Enabled = true;
                    if (good) { Store.SaveKey(Part.Key, t.Text.Trim()); f.DialogResult = DialogResult.OK; } else msg.Text = m;
                };
                f.Controls.AddRange(new Control[] { l, t, msg, ok, cancel }); f.AcceptButton = ok; f.CancelButton = cancel;
                if (f.ShowDialog(FindForm()) == DialogResult.OK) Refresh2();
            }
        }

        public static void Open(string url) { try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); } catch (Exception) { } }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; g.SmoothingMode = SmoothingMode.AntiAlias; g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
            if (picture != null)
            {
                Rectangle r = new Rectangle(18, 18, 160, 190);
                float sc = Math.Max(r.Width / (float)picture.Width, r.Height / (float)picture.Height);
                float w = picture.Width * sc, h = picture.Height * sc;
                GraphicsState st = g.Save();
                using (GraphicsPath clip = Round(r, 14)) { g.SetClip(clip); g.DrawImage(picture, r.X + (r.Width - w) / 2, r.Y + (r.Height - h) / 2, w, h); }
                g.Restore(st);
            }
            using (Font t = new Font("Segoe UI Semibold", 14f)) using (Font b = new Font("Segoe UI", 9.5f)) using (Font pr = new Font("Segoe UI Semibold", 11f))
            using (SolidBrush white = new SolidBrush(Color.White)) using (SolidBrush dim = new SolidBrush(Color.FromArgb(175, 175, 182)))
            {
                g.DrawString(Part.Name, t, white, 192, 16);
                g.DrawString(Part.Free ? "Free" : Part.Price + (Part.MacOnly ? "  ·  Mac" : "  ·  Mac and Windows"), pr, dim, 194, 48);
                g.DrawString(Part.Blurb, b, dim, new RectangleF(194, 78, 200, 80));
            }
            using (GraphicsPath p = Round(new Rectangle(0, 0, Width - 1, Height - 1), 20)) using (Pen pen = new Pen(Color.FromArgb(48, 48, 56))) g.DrawPath(pen, p);
        }

        public static GraphicsPath Round(Rectangle r, int rad)
        {
            GraphicsPath p = new GraphicsPath(); int d = rad * 2;
            p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure(); return p;
        }
    }

    public class MainForm : Form
    {
        public MainForm()
        {
            Text = "Weekscape";
            BackColor = Color.FromArgb(10, 10, 12); ForeColor = Color.White;
            FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false;
            ClientSize = new Size(880, 790); StartPosition = FormStartPosition.CenterScreen;
            Font = new Font("Segoe UI", 9f);
            Label title = new Label { Text = "Weekscape", Font = new Font("Segoe UI Semibold", 24f), AutoSize = true, Location = new Point(24, 18) };
            Label sub = new Label { Text = "Your week, all over your screen. Install the parts you want.", ForeColor = Color.FromArgb(175, 175, 182), Font = new Font("Segoe UI", 10.5f), AutoSize = true, Location = new Point(28, 66) };
            Button all = new Button { Text = "Get all four · $7.99", Location = new Point(660, 30), Size = new Size(196, 40), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(244, 244, 246), ForeColor = Color.Black, Font = new Font("Segoe UI Semibold", 10f), Cursor = Cursors.Hand };
            all.FlatAppearance.BorderSize = 0;
            all.Click += delegate { Card.Open(Store.BundleUrl); };
            Controls.AddRange(new Control[] { title, sub, all });
            for (int i = 0; i < Store.Parts.Length; i++)
            {
                Card c = new Card(Store.Parts[i]) { Location = new Point(24 + (i % 2) * 422, 110 + (i / 2) * 312) };
                Controls.Add(c);
            }
            LinkLabel about = new LinkLabel { Text = "About Weekscape, made by Arham Shah", AutoSize = true, Location = new Point(24, 752), LinkColor = Color.FromArgb(175, 175, 182), ActiveLinkColor = Color.White };
            about.Click += delegate { MessageBox.Show(this, "Weekscape 1.0\n\nDesigned and made by Arham Shah.\n\u00a9 2026 Arham Shah. All rights reserved.", "About Weekscape"); };
            Controls.Add(about);
        }
    }

    public static class Program
    {
        [STAThread]
        static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
