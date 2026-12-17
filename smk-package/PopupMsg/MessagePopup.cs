using System;
using System.Diagnostics;
using System.Windows.Forms;
using System.Drawing;

public class MessagePopup : Form
{

    public MessagePopup(string title, string message, string url)
    {
        // Form setup
        this.Text = title;
        this.Size = new Size(450, 200);
        this.StartPosition = FormStartPosition.CenterScreen;
        this.FormBorderStyle = FormBorderStyle.FixedDialog;
        this.TopMost = true;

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
    }

    // Entry point
    public static void Main(string[] args)
    {
        if (args.Length < 3) return;
        Application.EnableVisualStyles();
        Application.Run(new MessagePopup(args[0], args[1], args[2]));
    }
}