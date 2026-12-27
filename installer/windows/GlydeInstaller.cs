// Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
// The Glyde app for Windows: one download that installs the parts you want.
// The free lock screen installs straight away. Paid parts open Gumroad to buy.
// Two editions come from this one file. The free edition (built by default, and on GitHub) packs only the lock screen.
// The full edition (build.bat with EDITION=full) packs the paid parts inside the app too, each unlocked by its Gumroad
// licence key. It is the download buyers and testers get from Gumroad, and is never put on GitHub.
// Nothing is downloaded: every part is packed inside the app.
// C# 5, .NET Framework 4.5 and Windows Forms only, so build.bat can build it with the compiler that comes with Windows.
using System;
using System.Text;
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

[assembly: AssemblyTitle("Glyde")]
[assembly: AssemblyDescription("Glyde. Designed and made by Arham Shah.")]
[assembly: AssemblyCompany("Arham Shah")]
[assembly: AssemblyProduct("Glyde")]
[assembly: AssemblyCopyright("© 2026 Arham Shah. Designed and made by Arham Shah.")]
[assembly: AssemblyVersion("1.0.0.0")]

namespace Glyde
{
    public class Part
    {
        public string Key, Name, Blurb, Price, Gumroad, ProductId, WindowsZip, Picture;
        public bool Free, MacOnly;
    }

    public static class Store
    {
#if FULL
        public static readonly bool Full = true;
#else
        public static readonly bool Full = false;
#endif
        public const string BundleId = "IpR4QEc0j_qnilRMOaRMuQ==";
        public const string BundleUrl = "https://arhamster710.gumroad.com/l/vcdhb";
        public static readonly Part[] Parts = {
            new Part { Key = "wallpaper", Name = "Desktop wallpaper", Blurb = "Your iCloud week behind your windows, editable in place.", Price = "$4.99", Gumroad = "https://arhamster710.gumroad.com/l/imtea", ProductId = "H_9AAsbrfVe4tou6QEkYUQ==", MacOnly = true, Picture = "wallpaper.png" },
            new Part { Key = "screensaver", Name = "Screen saver", Blurb = "The floating clock with the date, in four colours.", Price = "$2.99", Gumroad = "https://arhamster710.gumroad.com/l/objimw", ProductId = "4sUdxfLlXQG4Kzv8EPBvlg==", WindowsZip = "Glyde-Clock-Windows.zip", Picture = "screensaver.png" },
            new Part { Key = "widgets", Name = "Widgets", Blurb = "Clock, Up next, Today and This week on your desktop.", Price = "$2.99", Gumroad = "https://arhamster710.gumroad.com/l/ljmwoa", ProductId = "bA9A34HzSjfFlJktPW_0lQ==", WindowsZip = "Glyde-Widgets-Windows.zip", Picture = "widgets.png" },
            new Part { Key = "lockscreen", Name = "Lock screen", Blurb = "48 pictures in four colours, and today's date every morning.", Price = "Free", Gumroad = "https://arhamster710.gumroad.com/l/lgtktx", ProductId = "QLbH87CXHcS3YvDZgEKMPQ==", WindowsZip = "Glyde-Lockscreen.zip", Free = true, Picture = "lockscreen.png" },
        };

        const string KeyPath = @"Software\Glyde\Licences";
        public static string SavedKey(string part)
        {
            try { using (RegistryKey k = Registry.CurrentUser.OpenSubKey(KeyPath)) return k == null ? null : k.GetValue(part) as string; } catch (Exception) { return null; }
        }
        public static void SaveKey(string part, string key)
        {
            try { using (RegistryKey k = Registry.CurrentUser.CreateSubKey(KeyPath)) k.SetValue(part, key); } catch (Exception) { }
        }

        // Checks a licence key with Gumroad. A key from the part itself or from the bundle unlocks it.
        const string TesterHash = "55c15c3e6146036b575ffe07f46ee507abf1105c8931042e270491de3321660f"; // only a fingerprint of the tester code is stored
        static bool IsTesterKey(string key)
        {
            using (var sha = System.Security.Cryptography.SHA256.Create())
            {
                byte[] h = sha.ComputeHash(Encoding.UTF8.GetBytes("glyde-tester:" + key));
                return BitConverter.ToString(h).Replace("-", "").ToLowerInvariant() == TesterHash;
            }
        }
        public static bool Verify(Part p, string key, out string message)
        {
            key = (key ?? "").Trim();
            message = "";
            if (IsTesterKey(key)) { message = "Unlocked with the tester code."; return true; }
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
            message = "Gumroad doesn't know that key for " + p.Name.ToLowerInvariant() + " or the Glyde set. Copy it again from your receipt.";
            return false;
        }

        // 1: a good key. -1: a key whose purchase was refunded, charged back or disputed. 0: not a good key.
        public static int Judge(string body)
        {
            if (!Regex.IsMatch(body ?? "", "\"success\"\\s*:\\s*true")) return 0;
            return Regex.IsMatch(body, "\"(refunded|chargebacked|disputed)\"\\s*:\\s*true") ? -1 : 1;
        }

        // The part's zip, packed inside the app as a resource named part-<key>.zip.
        public static Stream Packed(Part p)
        {
            if (p.WindowsZip == null) return null;
            return Assembly.GetExecutingAssembly().GetManifestResourceStream("part-" + p.Key + ".zip");
        }
    }

    // ---------- Drawing helpers: waves, glass, pills and the wallpaper's digits ----------
    public static class Look
    {
        public static readonly Color Ink = Color.FromArgb(244, 244, 246), Dim = Color.FromArgb(160, 244, 244, 246);
        public static readonly string[] Grey = { "#e2e2e6", "#9c9ca4", "#c4c4ca", "#7d7d86" };

        public static GraphicsPath Round(RectangleF r, float rad)
        {
            GraphicsPath p = new GraphicsPath(); float d = Math.Min(rad * 2, Math.Min(r.Width, r.Height));
            p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure(); return p;
        }

        // The Glyde waves, as on the wallpaper.
        public static void Waves(Graphics g, int W, int H)
        {
            g.Clear(Color.FromArgb(5, 5, 6));
            float s = Math.Max(W / 1600f, H / 1000f), ox = (W - 1600 * s) / 2, oy = (H - 1000 * s) / 2;
            float[][] wv = { new float[] { 210, 420, 40, 820, 420, 60 }, new float[] { 430, 460, 230, 900, 640, 240 }, new float[] { 650, 500, 440, 980, 860, 450 }, new float[] { 860, 540, 660, 1040, 1060, 680 } };
            GraphicsState st = g.Save(); g.TranslateTransform(ox, oy); g.ScaleTransform(s, s);
            foreach (float[] v in wv)
                using (GraphicsPath p = new GraphicsPath())
                {
                    p.AddBezier(-60, v[0], v[1], v[2], v[3], v[4], 1700, v[5]); p.AddLine(1700, v[5], 1700, 1100); p.AddLine(1700, 1100, -60, 1100); p.CloseFigure();
                    RectangleF r = p.GetBounds();
                    using (LinearGradientBrush br = new LinearGradientBrush(new PointF(r.Left, r.Top), new PointF(r.Left + r.Width * 1.5f, r.Top + r.Height * 3), Color.FromArgb(29, 32, 39), Color.FromArgb(10, 10, 12)))
                    {
                        ColorBlend cb = new ColorBlend(); cb.Colors = new[] { Color.FromArgb(29, 32, 39), Color.FromArgb(10, 10, 12), Color.FromArgb(10, 10, 12) }; cb.Positions = new[] { 0f, .55f / 3, 1f };
                        br.InterpolationColors = cb; g.FillPath(br, p);
                    }
                }
            g.Restore(st);
        }

        // A see-through glass panel with a soft shadow, a sheen and a bright rim.
        public static void Glass(Graphics g, RectangleF r, float rad, int strength)
        {
            for (int i = 6; i >= 1; i--)
                using (GraphicsPath sh = Round(new RectangleF(r.X - i * 2, r.Y - i * 2 + 10, r.Width + i * 4, r.Height + i * 4), rad + i * 2))
                using (SolidBrush b = new SolidBrush(Color.FromArgb(9, 0, 0, 0))) g.FillPath(b, sh);
            using (GraphicsPath p = Round(r, rad))
            {
                using (LinearGradientBrush f = new LinearGradientBrush(new PointF(r.X, r.Y), new PointF(r.X + r.Width * 0.6f, r.Bottom), Color.FromArgb(strength + 22, 255, 255, 255), Color.FromArgb(strength / 2, 255, 255, 255))) g.FillPath(f, p);
                using (SolidBrush dark = new SolidBrush(Color.FromArgb(70, 8, 8, 10))) g.FillPath(dark, p);
                GraphicsState st = g.Save(); g.SetClip(p);
                using (SolidBrush sheen = new SolidBrush(Color.FromArgb(12, 255, 255, 255))) g.FillEllipse(sheen, r.X - r.Width * 0.2f, r.Y - r.Height * 0.8f, r.Width * 0.95f, r.Height * 1.45f);
                g.Restore(st);
                using (LinearGradientBrush rim = new LinearGradientBrush(new PointF(0, r.Y), new PointF(0, r.Bottom + 1), Color.FromArgb(120, 255, 255, 255), Color.FromArgb(34, 255, 255, 255)))
                using (Pen pen = new Pen(rim, 1.2f)) g.DrawPath(pen, p);
            }
        }

        public static void Text(Graphics g, string s, float px, bool bold, Color c, RectangleF r, StringAlignment align)
        {
            using (Font f = new Font(bold ? "Segoe UI Semibold" : "Segoe UI", px, FontStyle.Regular, GraphicsUnit.Pixel))
            using (SolidBrush b = new SolidBrush(c))
            using (StringFormat sf = new StringFormat { Alignment = align, LineAlignment = StringAlignment.Near, Trimming = StringTrimming.EllipsisWord })
                g.DrawString(s, f, b, r, sf);
        }

        public static float Measure(Graphics g, string s, float px, bool bold)
        {
            using (Font f = new Font(bold ? "Segoe UI Semibold" : "Segoe UI", px, FontStyle.Regular, GraphicsUnit.Pixel)) return g.MeasureString(s, f).Width;
        }

        // A rounded pill button. Primary pills glow in the part's accent colours.
        public static void Pill(Graphics g, RectangleF r, string label, Color a, Color b, bool primary, bool hover, bool enabled)
        {
            using (GraphicsPath p = Round(r, r.Height / 2))
            {
                if (primary && enabled)
                {
                    using (GraphicsPath glow = Round(new RectangleF(r.X - 3, r.Y + 2, r.Width + 6, r.Height + 6), r.Height / 2 + 3)) using (SolidBrush gb = new SolidBrush(Color.FromArgb(hover ? 70 : 45, a))) g.FillPath(gb, glow);
                    using (LinearGradientBrush f = new LinearGradientBrush(new PointF(r.X, r.Y), new PointF(r.Right, r.Bottom), Lift(a, hover ? 20 : 0), Lift(b, hover ? 20 : 0))) g.FillPath(f, p);
                    using (Pen hi = new Pen(Color.FromArgb(110, 255, 255, 255), 1f)) g.DrawPath(hi, p);
                    Text(g, label, 14.5f, true, Color.FromArgb(18, 18, 20), new RectangleF(r.X, r.Y + (r.Height - 20) / 2, r.Width, 22), StringAlignment.Center);
                }
                else
                {
                    using (SolidBrush f = new SolidBrush(Color.FromArgb(enabled ? (hover ? 52 : 30) : 14, 255, 255, 255))) g.FillPath(f, p);
                    using (Pen rim = new Pen(Color.FromArgb(enabled ? 70 : 30, 255, 255, 255), 1f)) g.DrawPath(rim, p);
                    Text(g, label, 14.5f, true, Color.FromArgb(enabled ? 240 : 120, 255, 255, 255), new RectangleF(r.X, r.Y + (r.Height - 20) / 2, r.Width, 22), StringAlignment.Center);
                }
            }
        }

        static Color Lift(Color c, int d) { return Color.FromArgb(c.A, Math.Min(255, c.R + d), Math.Min(255, c.G + d), Math.Min(255, c.B + d)); }

        // ---- The wallpaper's digits (width 100, height 162, one thick round line each) ----
        static readonly string[] P = {
            "M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 L 80 112 C 80 128.569 66.569 142 50 142 C 33.431 142 20 128.569 20 112 Z",
            "M 20 36.8 L 48 20 L 48 142",
            "M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 C 80 87.1 20 95.64 20 142 L 80 142",
            "M 20 44.4 C 22.902 28.94 37.331 18.366 53.008 20.211 C 68.684 22.055 80.244 35.688 79.451 51.396 C 78.658 67.104 65.783 79.512 50 79.78 C 65.63 80.163 78.356 92.928 79.244 109.114 C 80.132 125.301 68.884 139.481 53.397 141.699 C 37.91 143.917 23.376 133.43 20 117.6",
            "M 33.6 20 L 20 95.64 L 80 95.64 M 72 56.6 L 72 142",
            "M 80 20 L 20 20 L 20 72.46 C 60 66.767 80 78.967 80 109.06 C 80 127.252 66.569 142 50 142 C 32.667 142 22.667 139.153 20 133.46",
            "M 76 20 C 38.667 36.267 20 66.933 20 112 C 20 128.569 33.431 142 50 142 C 66.569 142 80 128.569 80 112 L 80 109.78 C 80 93.211 66.569 79.78 50 79.78 C 33.431 79.78 20 93.211 20 109.78",
            "M 20 20 L 80 20 C 60 56.6 48.667 97.267 46 142",
            "M 50 20 C 66.569 20 80 33.382 80 49.89 C 80 66.398 66.569 79.78 50 79.78 C 33.431 79.78 20 66.398 20 49.89 C 20 33.382 33.431 20 50 20 M 50 79.78 C 66.569 79.78 80 93.708 80 110.89 C 80 128.072 66.569 142 50 142 C 33.431 142 20 128.072 20 110.89 C 20 93.708 33.431 79.78 50 79.78",
            "M 24 142 C 61.333 125.733 80 95.067 80 50 C 80 33.431 66.569 20 50 20 C 33.431 20 20 33.431 20 50 L 20 49.78 C 20 66.349 33.431 79.78 50 79.78 C 66.569 79.78 80 66.349 80 49.78" };
        static readonly Dictionary<char, GraphicsPath> cache = new Dictionary<char, GraphicsPath>();
        static GraphicsPath Glyph(char c)
        {
            GraphicsPath p; if (cache.TryGetValue(c, out p)) return p;
            p = new GraphicsPath(); string[] t = P[c - '0'].Split(' '); int i = 0; PointF cur = PointF.Empty;
            Func<float> n = () => float.Parse(t[i++], System.Globalization.CultureInfo.InvariantCulture);
            while (i < t.Length)
            {
                string k = t[i++];
                if (k == "M") { p.StartFigure(); cur = new PointF(n(), n()); }
                else if (k == "L") { PointF q = new PointF(n(), n()); p.AddLine(cur, q); cur = q; }
                else if (k == "C") { PointF a = new PointF(n(), n()), b = new PointF(n(), n()), e = new PointF(n(), n()); p.AddBezier(cur, a, b, e); cur = e; }
                else if (k == "Z") p.CloseFigure();
            }
            cache[c] = p; return p;
        }

        public static float DigitsWidth(string t, float h)
        {
            float sc = h / 162f, u = 0;
            for (int i = 0; i < t.Length; i++) u += (t[i] == ':' ? 30 : t[i] == '1' ? 68 : 100) - (i < t.Length - 1 && t[i] != ':' && t[i + 1] != ':' ? 14 : 0);
            return u * sc;
        }

        // Flat see-through digits, slightly tilted, like the screen saver.
        public static void Digits(Graphics g, string t, float x, float top, float h, string[] pal, double bob)
        {
            float[] tilt = { -5, 4, -3, 6 }, lift = { -0.03f, 0.025f, -0.02f, 0.03f };
            float sc = h / 162f; int k = 0;
            for (int i = 0; i < t.Length; i++)
            {
                char c = t[i]; float cw = (c == ':' ? 30 : c == '1' ? 68 : 100) * sc;
                if (c == ':')
                {
                    float d = 24 * sc, cx = x + cw / 2, hh = 122 * sc, T0 = 20 * sc;
                    using (SolidBrush b = new SolidBrush(Color.FromArgb(220, 255, 255, 255))) { g.FillEllipse(b, cx - d / 2, top + T0 + hh * .24f - d / 2, d, d); g.FillEllipse(b, cx - d / 2, top + T0 + hh * .76f - d / 2, d, d); }
                }
                else
                {
                    float wob = (float)Math.Sin(bob + k * 1.7) ;
                    GraphicsState st = g.Save();
                    g.TranslateTransform(x + cw / 2, top + h / 2 + lift[k % 4] * h + wob * h * 0.012f);
                    g.RotateTransform(tilt[k % 4] + wob * 0.8f);
                    g.TranslateTransform(-cw / 2, -h / 2); g.ScaleTransform(sc, sc);
                    using (Pen pen = new Pen(Color.FromArgb(205, ColorTranslator.FromHtml(pal[k % pal.Length])), 40)) { pen.StartCap = pen.EndCap = LineCap.Round; pen.LineJoin = LineJoin.Round; g.DrawPath(pen, Glyph(c)); }
                    g.Restore(st); k++;
                }
                x += cw - (i < t.Length - 1 && c != ':' && t[i + 1] != ':' ? 14 * sc : 0);
            }
        }
    }

    // ---------- One part's state ----------
    public class Slot
    {
        public Part Part; public Image Picture; public Color A, B; public string Note = ""; public int Progress = -1;
        public bool Unlocked { get { return Part.Free || Store.SavedKey(Part.Key) != null; } }
        public string Folder
        {
            get
            {
                if (Part.Key == "lockscreen") return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyPictures), "Glyde Lock Screen");
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Glyde", Part.Key);
            }
        }
        public bool Installed { get { return Directory.Exists(Folder) && Directory.GetFiles(Folder, "*", SearchOption.AllDirectories).Length > 0; } }
    }

    class Hit { public RectangleF R; public Action Act; }

    // ---------- The window, drawn by hand in the Glyde look ----------
    public class MainForm : Form
    {
        public readonly List<Slot> Slots = new List<Slot>();
        readonly List<Hit> hits = new List<Hit>();
        readonly System.Windows.Forms.Timer clock = new System.Windows.Forms.Timer();
        PointF mouse = new PointF(-1, -1);
        readonly DateTime started = DateTime.Now;
        public const int Wd = 1040, Ht = 930;
        static readonly string[][] Accents = { new[] { "#b18cfe", "#ff8fb1" }, new[] { "#ff8fb1", "#ffb36b" }, new[] { "#5ec8ff", "#47e0c4" }, new[] { "#65db39", "#47e0c4" } };

        public MainForm()
        {
            Text = "Glyde";
            FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(Wd, Ht); BackColor = Color.Black;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            for (int i = 0; i < Store.Parts.Length; i++)
            {
                Slot s = new Slot { Part = Store.Parts[i], A = ColorTranslator.FromHtml(Accents[i][0]), B = ColorTranslator.FromHtml(Accents[i][1]) };
                try { using (Stream st = Assembly.GetExecutingAssembly().GetManifestResourceStream(s.Part.Picture)) if (st != null) s.Picture = Image.FromStream(st); } catch (Exception) { }
                Slots.Add(s);
            }
            clock.Interval = 80; clock.Tick += delegate { Invalidate(new Rectangle(0, 0, Wd, 140)); }; clock.Start();
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            mouse = e.Location; bool over = hits.Exists(h => h.R.Contains(mouse));
            Cursor = over ? Cursors.Hand : Cursors.Default; Invalidate();
        }
        protected override void OnMouseLeave(EventArgs e) { mouse = new PointF(-1, -1); Invalidate(); }
        protected override void OnMouseClick(MouseEventArgs e)
        {
            Hit h = hits.FindLast(x => x.R.Contains(e.Location));
            if (h != null && h.Act != null) h.Act();
        }

        bool Hover(RectangleF r) { return r.Contains(mouse); }
        void Button(Graphics g, RectangleF r, string label, Slot s, bool primary, bool enabled, Action act)
        {
            Look.Pill(g, r, label, s == null ? Look.Ink : s.A, s == null ? Color.FromArgb(200, 200, 206) : s.B, primary, enabled && Hover(r), enabled);
            if (enabled) hits.Add(new Hit { R = r, Act = act });
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias; g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
            hits.Clear();
            Look.Waves(g, Wd, Ht);

            // Header: a live clock in the wallpaper's digits, the name and the set.
            DateTime now = DateTime.Now;
            string t = ((now.Hour + 11) % 12 + 1) + ":" + now.Minute.ToString("00");
            float ch = 78, cw = Look.DigitsWidth(t, ch);
            Look.Digits(g, t, 44, 34, ch, Look.Grey, (now - started).TotalSeconds * 0.9);
            float tx = 44 + cw + 26;
            Look.Text(g, "Glyde", 34, true, Look.Ink, new RectangleF(tx, 34, 400, 46), StringAlignment.Near);
            Look.Text(g, "Your week, all over your screen.", 15, false, Look.Dim, new RectangleF(tx + 2, 80, 420, 24), StringAlignment.Near);
            Slot bundle = new Slot { A = ColorTranslator.FromHtml("#f4f4f6"), B = ColorTranslator.FromHtml("#c9c9d2") };
            Button(g, new RectangleF(Wd - 44 - 214, 50, 214, 46), "Get all four · $7.99", bundle, true, true, delegate { Open(Store.BundleUrl); });

            // The four parts, on glass.
            float gap = 24, cardW = (Wd - 88 - gap) / 2, cardH = 356, top = 138;
            for (int i = 0; i < Slots.Count; i++)
            {
                RectangleF r = new RectangleF(44 + (i % 2) * (cardW + gap), top + (i / 2) * (cardH + gap), cardW, cardH);
                Card(g, Slots[i], r);
            }
            Look.Text(g, "About Glyde, made by Arham Shah", 13, false, Hover(new RectangleF(44, Ht - 38, 260, 22)) ? Look.Ink : Look.Dim, new RectangleF(44, Ht - 38, 300, 22), StringAlignment.Near);
            hits.Add(new Hit { R = new RectangleF(44, Ht - 38, 260, 22), Act = About });
            Look.Text(g, "© 2026 Arham Shah", 13, false, Color.FromArgb(90, 244, 244, 246), new RectangleF(Wd - 344, Ht - 38, 300, 22), StringAlignment.Far);
        }

        void Card(Graphics g, Slot s, RectangleF r)
        {
            Look.Glass(g, r, 26, 26);
            RectangleF pic = new RectangleF(r.X + 12, r.Y + 12, r.Width - 24, 164);
            if (s.Picture != null)
                using (GraphicsPath clip = Look.Round(pic, 18))
                {
                    GraphicsState st = g.Save(); g.SetClip(clip);
                    using (SolidBrush bg = new SolidBrush(Color.FromArgb(10, 10, 12))) g.FillRectangle(bg, pic);
                    float sc = Math.Max(pic.Width / s.Picture.Width, pic.Height / s.Picture.Height);
                    g.DrawImage(s.Picture, pic.X + (pic.Width - s.Picture.Width * sc) / 2, pic.Y + (pic.Height - s.Picture.Height * sc) / 2, s.Picture.Width * sc, s.Picture.Height * sc);
                    using (LinearGradientBrush fade = new LinearGradientBrush(new PointF(0, pic.Bottom - 50), new PointF(0, pic.Bottom + 1), Color.FromArgb(0, 0, 0, 0), Color.FromArgb(110, 0, 0, 0))) g.FillRectangle(fade, pic.X, pic.Bottom - 50, pic.Width, 51);
                    g.Restore(st);
                    using (Pen rim = new Pen(Color.FromArgb(40, 255, 255, 255))) g.DrawPath(rim, clip);
                }
            float x = r.X + 24, y = pic.Bottom + 16;
            Look.Text(g, s.Part.Name, 21, true, Look.Ink, new RectangleF(x, y, r.Width - 150, 30), StringAlignment.Near);
            // Price chip in the accent colours
            string price = s.Part.Free ? "Free" : s.Part.Price;
            float pw = Look.Measure(g, price, 13, true) + 22;
            RectangleF chip = new RectangleF(r.Right - 24 - pw, y + 3, pw, 26);
            using (GraphicsPath cp = Look.Round(chip, 13)) using (SolidBrush cb = new SolidBrush(Color.FromArgb(46, s.A))) using (Pen cpn = new Pen(Color.FromArgb(120, s.A))) { g.FillPath(cb, cp); g.DrawPath(cpn, cp); }
            Look.Text(g, price, 13, true, Lighter(s.A), new RectangleF(chip.X, chip.Y + 4, chip.Width, 20), StringAlignment.Center);
            string where = s.Part.MacOnly ? "Mac" : s.Part.Free ? "Mac, Windows, iPhone and iPad" : "Mac and Windows";
            Look.Text(g, where + " · " + s.Part.Blurb, 13.5f, false, Look.Dim, new RectangleF(x, y + 32, r.Width - 48, 40), StringAlignment.Near);

            float by = r.Bottom - 22 - 42;
            if (s.Progress >= 0)
            {
                RectangleF bar = new RectangleF(x, by + 14, r.Width - 48, 8);
                using (GraphicsPath bp = Look.Round(bar, 4)) using (SolidBrush bb = new SolidBrush(Color.FromArgb(40, 255, 255, 255))) g.FillPath(bb, bp);
                if (s.Progress > 0)
                    using (GraphicsPath fp = Look.Round(new RectangleF(bar.X, bar.Y, Math.Max(8, bar.Width * s.Progress / 100f), bar.Height), 4))
                    using (LinearGradientBrush fb = new LinearGradientBrush(new PointF(bar.X, 0), new PointF(bar.Right + 1, 0), s.A, s.B)) g.FillPath(fb, fp);
                Look.Text(g, "Installing… " + s.Progress + "%", 13, false, Look.Dim, new RectangleF(x, by - 12, 300, 20), StringAlignment.Near);
                return;
            }
            if (s.Note.Length > 0) Look.Text(g, s.Note, 13, false, Look.Dim, new RectangleF(x, by - 26, r.Width - 48, 20), StringAlignment.Near);
            if (s.Part.MacOnly) { Button(g, new RectangleF(x, by, 150, 42), "Mac only", s, false, false, null); Look.Text(g, "Install it with the Glyde app for Mac.", 13, false, Look.Dim, new RectangleF(x + 166, by + 11, 300, 20), StringAlignment.Near); return; }
            if (!Store.Full && !s.Part.Free)
            {
                // The free edition has no paid parts inside. Buying sends the full app with the Gumroad receipt.
                Button(g, new RectangleF(x, by, 150, 42), "Buy · " + s.Part.Price, s, true, true, delegate { Open(s.Part.Gumroad); });
                Look.Text(g, "Full app comes with your receipt.", 13, false, Look.Dim, new RectangleF(x + 166, by + 11, r.Width - 214, 20), StringAlignment.Near);
                return;
            }
            if (!s.Unlocked)
            {
                Button(g, new RectangleF(x, by, 150, 42), "Buy · " + s.Part.Price, s, true, true, delegate { Open(s.Part.Gumroad); });
                Button(g, new RectangleF(x + 162, by, 190, 42), "I have a licence key", s, false, true, delegate { AskKey(s); });
                return;
            }
            bool inst = s.Installed;
            Button(g, new RectangleF(x, by, 150, 42), inst ? "Install again" : "Install", s, true, true, delegate { Install(s); });
            string more = s.Part.Key == "lockscreen" ? "Today's date daily" : s.Part.Key == "widgets" ? "Open widgets" : "Screen saver settings";
            if (inst) Button(g, new RectangleF(x + 162, by, 210, 42), more, s, false, true, delegate { Extra(s); });
            else if (s.Note.Length == 0) Look.Text(g, s.Part.Free ? "Free. Nothing to buy." : "Unlocked with your licence key.", 13, false, Look.Dim, new RectangleF(x + 166, by + 11, 300, 20), StringAlignment.Near);
        }

        static Color Lighter(Color c) { return Color.FromArgb(Math.Min(255, c.R + 60), Math.Min(255, c.G + 60), Math.Min(255, c.B + 60)); }

        public static void Open(string url) { try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); } catch (Exception) { } }

        void About()
        {
            MessageBox.Show(this, "Glyde 1.0\n\nDesigned and made by Arham Shah.\n\u00a9 2026 Arham Shah. All rights reserved.", "About Glyde");
        }

        // ---------- Installing ----------
        public void Install(Slot s)
        {
            string tmp = Path.Combine(Path.GetTempPath(), "glyde-" + Guid.NewGuid().ToString("N") + ".zip");
            try
            {
                using (Stream src = Store.Packed(s.Part))
                {
                    if (src == null) { s.Note = "This part isn't packed in this copy of Glyde."; Invalidate(); return; }
                    s.Note = "Installing…"; Invalidate(); Update();
                    using (FileStream f = File.Create(tmp)) src.CopyTo(f);
                }
                Unpack(s, tmp); s.Note = "Installed."; Invalidate(); Extra(s);
            }
            catch (Exception ex) { s.Note = "Couldn't install: " + ex.Message; }
            finally { try { File.Delete(tmp); } catch (Exception) { } Invalidate(); }
        }

        public static void Unpack(Slot s, string zip)
        {
            if (s.Part.Key == "widgets") foreach (Process p in Process.GetProcessesByName("GlydeWidgets")) { try { p.Kill(); p.WaitForExit(3000); } catch (Exception) { } }
            if (Directory.Exists(s.Folder)) Directory.Delete(s.Folder, true);
            Directory.CreateDirectory(s.Folder);
            ZipFile.ExtractToDirectory(zip, s.Folder);
        }

        static string Find(string dir, string pattern)
        {
            string[] f = Directory.GetFiles(dir, pattern, SearchOption.AllDirectories);
            return f.Length > 0 ? f[0] : null;
        }

        void Extra(Slot s)
        {
            try
            {
                if (s.Part.Key == "screensaver") { string scr = Find(s.Folder, "*.scr"); if (scr != null) Process.Start("rundll32.exe", "desk.cpl,InstallScreenSaver \"" + scr + "\""); }
                else if (s.Part.Key == "widgets") { string exe = Find(s.Folder, "GlydeWidgets.exe"); if (exe != null) Process.Start(exe); }
                else if (s.Part.Key == "lockscreen")
                {
                    string ps = Find(s.Folder, "set-windows-lockscreen.ps1");
                    if (ps != null && MessageBox.Show(this, "Set today's date as your lock screen, and update it every morning?", "Glyde lock screen", MessageBoxButtons.YesNo) == DialogResult.Yes)
                        Process.Start("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -File \"" + ps + "\" -Install -Colour Grey");
                    else Process.Start("explorer.exe", "\"" + s.Folder + "\"");
                }
            }
            catch (Exception ex) { s.Note = ex.Message; Invalidate(); }
        }

        public void AskKey(Slot s)
        {
            using (KeyForm f = new KeyForm(s)) { if (f.ShowDialog(this) == DialogResult.OK) { s.Note = "Unlocked. Click Install."; Invalidate(); } }
        }
    }

    // ---------- The licence key window, in the same look ----------
    public class KeyForm : Form
    {
        readonly Slot slot;
        public readonly TextBox Box = new TextBox();
        string message = "";
        bool checking;
        RectangleF unlock, cancel;
        PointF mouse = new PointF(-1, -1);

        public KeyForm(Slot s)
        {
            slot = s;
            Text = "Licence key · " + s.Part.Name;
            FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = false; MinimizeBox = false; ShowInTaskbar = false;
            StartPosition = FormStartPosition.CenterParent; ClientSize = new Size(520, 270);
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
            Box.BorderStyle = BorderStyle.None; Box.BackColor = Color.FromArgb(28, 28, 32); Box.ForeColor = Color.White;
            Box.Font = new Font("Consolas", 12f); Box.Location = new Point(48, 128); Box.Width = 424;
            Box.KeyDown += (o, e) => { if (e.KeyCode == Keys.Enter) { e.SuppressKeyPress = true; Check(); } if (e.KeyCode == Keys.Escape) Close(); };
            Controls.Add(Box);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
            Look.Waves(g, ClientSize.Width, ClientSize.Height);
            Look.Glass(g, new RectangleF(16, 16, ClientSize.Width - 32, ClientSize.Height - 32), 22, 26);
            Look.Text(g, "Unlock " + slot.Part.Name.ToLowerInvariant(), 20, true, Look.Ink, new RectangleF(36, 32, 440, 30), StringAlignment.Near);
            Look.Text(g, "Paste the licence key from your Gumroad receipt for " + slot.Part.Name.ToLowerInvariant() + " or for the Glyde set.", 13.5f, false, Look.Dim, new RectangleF(36, 66, 450, 40), StringAlignment.Near);
            RectangleF field = new RectangleF(36, 116, 448, 40);
            using (GraphicsPath p = Look.Round(field, 12)) using (SolidBrush b = new SolidBrush(Color.FromArgb(28, 28, 32))) using (Pen pn = new Pen(Color.FromArgb(Box.Focused ? 180 : 70, slot.A), 1.4f)) { g.FillPath(b, p); g.DrawPath(pn, p); }
            if (message.Length > 0) Look.Text(g, message, 12.5f, false, Color.FromArgb(255, 143, 122), new RectangleF(36, 162, 450, 36), StringAlignment.Near);
            cancel = new RectangleF(ClientSize.Width - 36 - 110 - 10 - 130, ClientSize.Height - 36 - 40, 110, 40);
            unlock = new RectangleF(ClientSize.Width - 36 - 130, ClientSize.Height - 36 - 40, 130, 40);
            Look.Pill(g, cancel, "Cancel", slot.A, slot.B, false, cancel.Contains(mouse), true);
            Look.Pill(g, unlock, checking ? "Checking…" : "Unlock", slot.A, slot.B, true, unlock.Contains(mouse), !checking);
        }

        protected override void OnMouseMove(MouseEventArgs e) { mouse = e.Location; Cursor = unlock.Contains(mouse) || cancel.Contains(mouse) ? Cursors.Hand : Cursors.Default; Invalidate(); }
        protected override void OnMouseClick(MouseEventArgs e)
        {
            if (cancel.Contains(e.Location)) { DialogResult = DialogResult.Cancel; Close(); }
            else if (unlock.Contains(e.Location)) Check();
        }

        void Check()
        {
            if (checking) return;
            checking = true; message = ""; Invalidate(); Update();
            string m; bool good = Store.Verify(slot.Part, Box.Text, out m);
            checking = false;
            if (good) { Store.SaveKey(slot.Part.Key, Box.Text.Trim()); DialogResult = DialogResult.OK; Close(); }
            else { message = m; Invalidate(); }
        }

        public void ShowMessage(string m) { message = m; Invalidate(); }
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
