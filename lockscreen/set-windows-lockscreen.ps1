# Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
# Weekscape: sets today's date as the Windows lock screen, in the Weekscape digits.
# Run once:            powershell -ExecutionPolicy Bypass -File set-windows-lockscreen.ps1 -Colour Ocean
# Run every morning:   powershell -ExecutionPolicy Bypass -File set-windows-lockscreen.ps1 -Install -Colour Ocean
param([ValidateSet("Grey","Candy","Ocean","Sunset")][string]$Colour = "Grey", [switch]$Install, [switch]$Uninstall)
$ErrorActionPreference = "Stop"
# The Windows lock screen API is only reachable from Windows PowerShell 5.1 (powershell.exe), not PowerShell 7.
if ($PSVersionTable.PSEdition -eq "Core") {
  $passOn = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $PSCommandPath, "-Colour", $Colour)
  if ($Install) { $passOn += "-Install" }; if ($Uninstall) { $passOn += "-Uninstall" }
  & powershell.exe @passOn; exit $LASTEXITCODE
}
$task = "Weekscape lock screen"
if ($Uninstall) { Unregister-ScheduledTask -TaskName $task -Confirm:$false -ErrorAction SilentlyContinue; "Removed the daily update."; return }
if ($Install) {
  $cmd = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Colour $Colour"
  $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $cmd
  $triggers = @((New-ScheduledTaskTrigger -Daily -At 12:01am), (New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME))
  Register-ScheduledTask -TaskName $task -Action $action -Trigger $triggers -Settings (New-ScheduledTaskSettingsSet -StartWhenAvailable) -Force | Out-Null
  "The lock screen will update every day at midnight and when you sign in."
}

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Globalization;
public static class WeekscapeLock {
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
  static GraphicsPath Glyph(char c) {
    GraphicsPath p = new GraphicsPath(); string[] t = P[c - '0'].Split(' '); int i = 0; PointF cur = PointF.Empty;
    Func<float> n = () => float.Parse(t[i++], CultureInfo.InvariantCulture);
    while (i < t.Length) { string k = t[i++];
      if (k == "M") { p.StartFigure(); cur = new PointF(n(), n()); }
      else if (k == "L") { PointF q = new PointF(n(), n()); p.AddLine(cur, q); cur = q; }
      else if (k == "C") { PointF a = new PointF(n(), n()), b = new PointF(n(), n()), e = new PointF(n(), n()); p.AddBezier(cur, a, b, e); cur = e; }
      else if (k == "Z") p.CloseFigure(); }
    return p;
  }
  public static void Render(string file, int W, int H, string[] pal) {
    float[] tilt = { -5, 4, -3, 6 }, lift = { -0.03f, 0.025f, -0.02f, 0.03f };
    using (Bitmap b = new Bitmap(W, H)) using (Graphics g = Graphics.FromImage(b)) {
      g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
      g.Clear(Color.FromArgb(5, 5, 6));
      float s = Math.Max(W / 1600f, H / 1000f), ox = (W - 1600 * s) / 2, oy = (H - 1000 * s) / 2;
      float[][] wv = { new float[] { 210, 420, 40, 820, 420, 60 }, new float[] { 430, 460, 230, 900, 640, 240 }, new float[] { 650, 500, 440, 980, 860, 450 }, new float[] { 860, 540, 660, 1040, 1060, 680 } };
      GraphicsState st = g.Save(); g.TranslateTransform(ox, oy); g.ScaleTransform(s, s);
      foreach (float[] v in wv) using (GraphicsPath p = new GraphicsPath()) {
        p.AddBezier(-60, v[0], v[1], v[2], v[3], v[4], 1700, v[5]); p.AddLine(1700, v[5], 1700, 1100); p.AddLine(1700, 1100, -60, 1100); p.CloseFigure();
        RectangleF r = p.GetBounds();
        using (LinearGradientBrush br = new LinearGradientBrush(new PointF(r.Left, r.Top), new PointF(r.Left + r.Width * 1.5f, r.Top + r.Height * 3), Color.FromArgb(29, 32, 39), Color.FromArgb(10, 10, 12))) {
          ColorBlend cb = new ColorBlend(); cb.Colors = new[] { Color.FromArgb(29, 32, 39), Color.FromArgb(10, 10, 12), Color.FromArgb(10, 10, 12) }; cb.Positions = new[] { 0f, .55f / 3, 1f };
          br.InterpolationColors = cb; g.FillPath(br, p); } }
      g.Restore(st);
      DateTime now = DateTime.Now; string day = now.Day.ToString(); float u = Math.Min(W, H), h = u * 0.42f, sc = h / 162, w = 100 * sc;
      float tot = 0; foreach (char c in day) tot += (c == '1' ? 68 : 100) * sc; tot -= w * 0.14f * (day.Length - 1);
      float x = (W - tot) / 2, top = H - h - H * 0.2f;
      for (int k = 0; k < day.Length; k++) { char c = day[k]; float cw = (c == '1' ? 68 : 100) * sc;
        GraphicsState s2 = g.Save(); g.TranslateTransform(x + cw / 2, top + h / 2 + lift[k % 4] * h); g.RotateTransform(tilt[k % 4]); g.TranslateTransform(-cw / 2, -h / 2); g.ScaleTransform(sc, sc);
        using (Pen pen = new Pen(Color.FromArgb(204, ColorTranslator.FromHtml(pal[k % 4])), 40)) { pen.StartCap = pen.EndCap = LineCap.Round; pen.LineJoin = LineJoin.Round; g.DrawPath(pen, Glyph(c)); }
        g.Restore(s2); x += cw - w * 0.14f; }
      string label = now.ToString("dddd", CultureInfo.CurrentCulture) + " · " + now.ToString("MMMM", CultureInfo.CurrentCulture);
      using (Font f = new Font("Segoe UI Semibold", u * 0.05f, FontStyle.Regular, GraphicsUnit.Pixel)) using (SolidBrush tb = new SolidBrush(Color.FromArgb(235, 255, 255, 255))) {
        SizeF ts = g.MeasureString(label, f); g.DrawString(label, f, tb, (W - ts.Width) / 2, top + h + u * 0.04f); }
      using (Font cf = new Font("Segoe UI", u * 0.016f, FontStyle.Regular, GraphicsUnit.Pixel)) using (SolidBrush cb2 = new SolidBrush(Color.FromArgb(72, 255, 255, 255))) {
        string credit = "Weekscape by Arham Shah"; SizeF cs = g.MeasureString(credit, cf); g.DrawString(credit, cf, cb2, (W - cs.Width) / 2, H - u * 0.04f - cs.Height); }
      b.Save(file, ImageFormat.Jpeg);
    }
  }
}
"@

$pal = @{ Grey = @("#e2e2e6","#9c9ca4","#c4c4ca","#7d7d86"); Candy = @("#ff8fb1","#ffb36b","#ffe066","#c79bff"); Ocean = @("#5ec8ff","#3f7cff","#47e0c4","#8fb4ff"); Sunset = @("#ff6a52","#ff9e45","#ffcf5a","#ff5fa2") }
Add-Type -AssemblyName System.Windows.Forms
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$dir = Join-Path $env:LOCALAPPDATA "Weekscape"; New-Item -ItemType Directory -Force -Path $dir | Out-Null
# Windows only notices a new lock screen picture when the file name changes, so use the date in the name.
Get-ChildItem $dir -Filter "lockscreen-*.jpg" -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue
$file = Join-Path $dir ("lockscreen-" + (Get-Date -Format "yyyy-MM-dd") + ".jpg")
[WeekscapeLock]::Render($file, [Math]::Max(1920, $screen.Width), [Math]::Max(1080, $screen.Height), $pal[$Colour])

# Set it with the Windows lock screen API.
[Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime] | Out-Null
[Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq "IAsyncOperation``1" })[0]
$asAction = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq "IAsyncAction" })[0]
$op = [Windows.Storage.StorageFile]::GetFileFromPathAsync($file)
$sf = $asTask.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null, @($op)).Result
$asAction.Invoke($null, @([Windows.System.UserProfile.LockScreen]::SetImageFileAsync($sf))).Wait()
"Lock screen set: $file"
