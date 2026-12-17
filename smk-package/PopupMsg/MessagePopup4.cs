using System;
using System.Diagnostics;
using System.Windows.Forms;
using System.Drawing;
using System.Runtime.InteropServices;

public class MessagePopup : Form
{
    // Win32 API imports
    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, 
        int X, int Y, int cx, int cy, uint uFlags);

    [DllImport("user32.dll")]
    private static extern bool SetForegroundWindow(IntPtr hWnd);

    private const uint SWP_NOSIZE = 0x0001;
    private const uint SWP_NOMOVE = 0x0002;
    private const uint SWP_SHOWWINDOW = 0x0040;
    private static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);


    public MessagePopup(string title, string message, string url)
    {
        // Form setup
        this.Text = title;
        this.Size = new Size(450, 200);
        this.StartPosition = FormStartPosition.CenterScreen;
        this.FormBorderStyle = FormBorderStyle.FixedDialog;
        this.TopMost = true;
        this.MaximizeBox = false;

        // Message label
        Label lblMessage = new Label();
        lblMessage.Text = message;
        lblMessage.Location = new Point(20, 20);
        lblMessage.AutoSize = true;
        this.Controls.Add(lblMessage);

        // Clickable link
        LinkLabel link = new LinkLabel();
        link.Text = url;
        link.Location = new Point(20, 60);
        link.AutoSize = true;
        link.LinkClicked += (sender, e) => {
            Process.Start(url); // Opens in default browser
            this.Close();
        };
        this.Controls.Add(link);

        // OK button
        Button btnOK = new Button();
        btnOK.Text = "OK";
        btnOK.Location = new Point(180, 100);
        btnOK.Click += (sender, e) => this.Close();
        this.Controls.Add(btnOK);

        this.Load += (sender, e) => ForceTopMost();
        this.Activated += (sender, e) => ForceTopMost();
    }

    private void ForceTopMost()
    {
        // Win32-level topmost (stronger than .NET's TopMost)
        SetWindowPos(this.Handle, HWND_TOPMOST, 0, 0, 0, 0, 
            SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
        
        // Force bring to foreground
        SetForegroundWindow(this.Handle);
    }

    [STAThread]
    public static void Main(string[] args)
    {
        if (args.Length < 3) return;
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new MessagePopup(args[0], args[1], args[2]));
    }

    
}