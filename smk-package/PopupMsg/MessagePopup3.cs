using System;
using System.Diagnostics;
using System.Windows.Forms;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Security.Principal;

public class MessagePopup : Form
{
    // Window Station API
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr OpenWindowStation(string lpszWinSta, bool fInherit, uint dwDesiredAccess);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool SetProcessWindowStation(IntPtr hWinSta);

    // UI Initialization Fix
    [DllImport("user32.dll")]
    private static extern bool SetProcessDPIAware();

    public MessagePopup(string title, string message, string url)
    {
        // 1. Enable High-DPI awareness (critical for modern Windows)
        if (Environment.OSVersion.Version.Major >= 6) // Vista+
            SetProcessDPIAware();

        // 2. Initialize core form properties FIRST
        this.Text = title;
        this.Size = new Size(450, 200);
        this.StartPosition = FormStartPosition.CenterScreen;
        this.FormBorderStyle = FormBorderStyle.FixedDialog;
        this.BackColor = Color.White; // Explicit background
        this.Opacity = 1.0; // Force opaque

        // 3. Attempt desktop attachment (only if running as SYSTEM)
        if (IsRunningAsSystem())
        {
            IntPtr hWinSta = OpenWindowStation("winsta0", false, 0x000F0000); // GENERIC_ALL
            if (hWinSta != IntPtr.Zero)
            {
                SetProcessWindowStation(hWinSta);
            }
        }

        // 4. Create controls with proper parenting
        Label lblMessage = new Label
        {
            Text = message,
            Location = new Point(20, 20),
            AutoSize = true,
            BackColor = Color.White // Fix transparency
        };

        LinkLabel link = new LinkLabel
        {
            Text = url,
            Location = new Point(20, 60),
            AutoSize = true,
            LinkColor = Color.Blue,
            ActiveLinkColor = Color.Red,
            BackColor = Color.White
        };

        Button btnOK = new Button
        {
            Text = "OK",
            Location = new Point(180, 100),
            BackColor = SystemColors.ButtonFace
        };

        // 5. Add event handlers
        link.LinkClicked += (s, e) => Process.Start(url);
        btnOK.Click += (s, e) => this.Close();

        // 6. Add controls to form WITH proper z-order
        this.Controls.AddRange(new Control[] { lblMessage, link, btnOK });

        // 7. Force handle creation
        this.CreateControl();
    }

    private bool IsRunningAsSystem()
    {
        return WindowsIdentity.GetCurrent().IsSystem;
    }

    [STAThread]
    public static void Main(string[] args)
    {
        // Critical: Must be called before any UI operations
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);

        if (args.Length >= 3)
        {
            try
            {
                Application.Run(new MessagePopup(args[0], args[1], args[2]));
            }
            catch (Exception ex)
            {
                var msg = ex.Message;
                EventLog.WriteEntry("Application", 
                    "MessagePopup failed: {msg}", 
                    EventLogEntryType.Error,
                    1000);
            }
        }
    }
}