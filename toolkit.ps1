# SUtility 6.0 - Administration Studio. Original utility by Salman.
# Windows PowerShell 5.1, Windows 10 (1809+) and Windows 11.
[CmdletBinding()]
param([string]$StartPage='Dashboard',[string]$StartAction='',[string]$StartView='',[string]$Selection='')
& {
$ErrorActionPreference = 'Stop'
$entryFile = $PSCommandPath
if ($env:OS -ne 'Windows_NT') { throw 'SUtility requires Windows.' }
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
 $targetScript = $entryFile
 if (-not $targetScript -or -not [IO.File]::Exists($targetScript)) {
  $runDir = Join-Path $env:LOCALAPPDATA 'SUtility'
  [void][IO.Directory]::CreateDirectory($runDir)
  $targetScript = Join-Path $runDir 'SUtility-run.ps1'
  $header = "[CmdletBinding()]`r`nparam([string]`$StartPage='Dashboard',[string]`$StartAction='',[string]`$StartView='',[string]`$Selection='')`r`n& {`r`n"
  $body = $MyInvocation.MyCommand.ToString()
  [IO.File]::WriteAllText($targetScript, ($header + $body + "`r`n}"), (New-Object Text.UTF8Encoding($false)))
 }
 $psExe = $null
 $psCandidates = @()
 if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { $psCandidates += (Join-Path $env:SystemRoot 'Sysnative\WindowsPowerShell\v1.0\powershell.exe') }
 $psCandidates += (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
 $psCandidates += (Join-Path $PSHOME 'powershell.exe')
 foreach ($c in $psCandidates) { if ($c -and [IO.File]::Exists($c)) { $psExe = $c; break } }
 if (-not $psExe) { throw 'Windows PowerShell executable not found.' }
 $elevArgs = '-NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "' + $targetScript + '"'
 if ($StartPage -and $StartPage -ne 'Dashboard') { $elevArgs += ' -StartPage "' + $StartPage + '"' }
 if ($StartAction) { $elevArgs += ' -StartAction "' + $StartAction + '"' }
 if ($StartView) { $elevArgs += ' -StartView "' + $StartView + '"' }
 if ($Selection) { $elevArgs += ' -Selection ' + $Selection }
 try {
  Start-Process -FilePath $psExe -Verb RunAs -WindowStyle Hidden -ArgumentList $elevArgs -ErrorAction Stop
 } catch {
  $ex = $_.Exception; $canceled = $false
  while ($null -ne $ex) { if ($ex -is [ComponentModel.Win32Exception] -and $ex.NativeErrorCode -eq 1223) { $canceled = $true; break }; $ex = $ex.InnerException }
  if (-not $canceled) { throw }
 }
 return
}
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Open Windows PowerShell 5.1 (STA) to launch SUtility.' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Data
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$state = @{ Dark=$false; Category='All tools'; Favorites=@{}; Recent=@{}; Processes=(New-Object Collections.ArrayList); Animations=$true; Session=$null; TerminalError=$null; Closing=$false; PageEpoch=0; ReadToken=0; PendingRead=$null; ReadJob=$null }
$tools = @(
 [pscustomobject]@{Name='Chris Titus WinUtil';Author='Chris Titus Tech';Category='Optimization';Description='Windows tweaks, application management, repair and updates.';Url='https://christitus.com/win';Repo='https://github.com/ChrisTitusTech/winutil';Mode='GUI';Glyph='E945';Color='#818CF8';Admin=$true},
 [pscustomobject]@{Name='Microsoft Activation Scripts';Author='MAS project';Category='Licensing';Description='Third-party Windows and Office licensing utility. Authorized use only.';Url='https://get.activated.win';Repo='https://github.com/massgravel/Microsoft-Activation-Scripts';Mode='Terminal';Glyph='E8D7';Color='#C084FC';Admin=$true},
 [pscustomobject]@{Name='Win11Debloat';Author='Raphire';Category='Optimization';Description='Interactive Windows decluttering, privacy and customization.';Url='https://debloat.raphi.re/';Repo='https://github.com/Raphire/Win11Debloat';Mode='Terminal';Glyph='E74D';Color='#34D399';Admin=$true},
 [pscustomobject]@{Name='Windows Setup Utility';Author='MRGARGSIR';Category='Optimization';Description='Graphical Windows setup, privacy, tweaks and maintenance.';Url='https://mrgargsir.github.io/winsetup/win';Repo='https://github.com/mrgargsir/winsetup';Mode='GUI';Glyph='E713';Color='#38BDF8';Admin=$true},
 [pscustomobject]@{Name='IT Support Toolkit';Author='iN4sser';Category='Repair';Description='Interactive system diagnostics and IT administration repairs.';Url='https://raw.githubusercontent.com/iN4sser/IT-Support-Toolkit/main/toolkit.ps1';Repo='https://github.com/iN4sser/IT-Support-Toolkit';Mode='Terminal';Glyph='E90F';Color='#FBBF24';Admin=$true},
 [pscustomobject]@{Name='Fix My Windows';Author='SubhanRaj';Category='Repair';Description='Windows recovery, printer fixes and network troubleshooting.';Url='https://fix-my-windows.pages.dev/run.ps1';Repo='https://github.com/SubhanRaj/fix-my-windows';Mode='Terminal';Glyph='E912';Color='#FB923C';Admin=$true},
 [pscustomobject]@{Name='WinTools';Author='Poziel';Category='Utilities';Description='On-demand utilities; may temporarily download portable executables.';Url='https://wintools.poziel.dev/get';Repo='https://github.com/poziel/wintools';Mode='Terminal';Glyph='E81E';Color='#2DD4BF';Admin=$true},
 [pscustomobject]@{Name='WinScript';Author='flick9000';Category='Optimization';Description='Script builder; downloads and launches a temporary portable EXE.';Url='https://winscript.cc/irm';Repo='https://github.com/flick9000/winscript';Mode='GUI';Glyph='E943';Color='#F472B6';Admin=$true},
 [pscustomobject]@{Name='WinRAR';Author='neuralpain';Category='Utilities';Description='One-click WinRAR installer and license utility.';Url='https://raw.githubusercontent.com/neuralpain/oneclickwinrar/refs/heads/main/oneclickrar.ps1';AltUrl='https://raw.githubusercontent.com/neuralpain/oneclickwinrar/refs/heads/main/licenserar.ps1';Repo='https://github.com/neuralpain/oneclickwinrar';Mode='Terminal';Glyph='E7B8';Color='#F59E0B';Admin=$true}
)

# A native pseudoconsole. The renderer supports basic VT cursor control, not a full Windows Terminal emulator.
$native = @'
using System;
using System.Text;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Collections.Concurrent;
using Microsoft.Win32.SafeHandles;
namespace SUtility {
 public sealed class Pty : IDisposable {
  [StructLayout(LayoutKind.Sequential)] struct COORD { public short X,Y; public COORD(short x,short y){X=x;Y=y;} }
  [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] struct SI { public int cb; public string reserved,desktop,title; public int x,y,xsize,ysize,xchars,ychars,fill,flags; public short show,cbreserved; public IntPtr reserved2,stdin,stdout,stderr; }
  [StructLayout(LayoutKind.Sequential)] struct SX { public SI si; public IntPtr attrs; }
  [StructLayout(LayoutKind.Sequential)] struct PI { public IntPtr process,thread; public int pid,tid; }
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool CreatePipe(out IntPtr r,out IntPtr w,IntPtr a,int size);
  [DllImport("kernel32.dll")] static extern int CreatePseudoConsole(COORD s,IntPtr r,IntPtr w,int flags,out IntPtr h);
  [DllImport("kernel32.dll")] static extern void ClosePseudoConsole(IntPtr h);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool InitializeProcThreadAttributeList(IntPtr p,int count,int flags,ref IntPtr size);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool UpdateProcThreadAttribute(IntPtr p,uint flags,IntPtr attr,IntPtr value,IntPtr size,IntPtr prev,IntPtr ret);
  [DllImport("kernel32.dll",SetLastError=true)] static extern void DeleteProcThreadAttributeList(IntPtr p);
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool CreateProcess(string app,StringBuilder command,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr env,string cwd,ref SX si,out PI pi);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll",SetLastError=true)] static extern uint WaitForSingleObject(IntPtr h,uint ms);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool TerminateProcess(IntPtr h,uint code);
  IntPtr hp,process; FileStream input,output; Thread reader; volatile bool closed; public readonly ConcurrentQueue<string> Chunks=new ConcurrentQueue<string>();
  static void Check(bool b){if(!b)throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());}
  public Pty(string exe,string command,int cols,int rows){
   IntPtr ir=IntPtr.Zero,iw=IntPtr.Zero,orr=IntPtr.Zero,ow=IntPtr.Zero,attr=IntPtr.Zero; bool initialized=false;
   try { Check(CreatePipe(out ir,out iw,IntPtr.Zero,0)); Check(CreatePipe(out orr,out ow,IntPtr.Zero,0));
    int hr=CreatePseudoConsole(new COORD((short)cols,(short)rows),ir,ow,0,out hp); if(hr!=0)Marshal.ThrowExceptionForHR(hr);
    CloseHandle(ir);ir=IntPtr.Zero;CloseHandle(ow);ow=IntPtr.Zero;
    input=new FileStream(new SafeFileHandle(iw,true),FileAccess.Write);iw=IntPtr.Zero;
    output=new FileStream(new SafeFileHandle(orr,true),FileAccess.Read);orr=IntPtr.Zero;
    IntPtr sz=IntPtr.Zero;InitializeProcThreadAttributeList(IntPtr.Zero,1,0,ref sz);attr=Marshal.AllocHGlobal(sz);Check(InitializeProcThreadAttributeList(attr,1,0,ref sz));initialized=true;
    Check(UpdateProcThreadAttribute(attr,0,new IntPtr(0x00020016),hp,new IntPtr(IntPtr.Size),IntPtr.Zero,IntPtr.Zero));
    SX sx=new SX();sx.si.cb=Marshal.SizeOf(typeof(SX));sx.attrs=attr;PI pi;
    Check(CreateProcess(exe,new StringBuilder(command),IntPtr.Zero,IntPtr.Zero,false,0x00080000,IntPtr.Zero,null,ref sx,out pi));process=pi.process;CloseHandle(pi.thread);
    reader=new Thread(Read);reader.IsBackground=true;reader.Start();
   } catch {Dispose();throw;} finally {if(initialized)DeleteProcThreadAttributeList(attr);if(attr!=IntPtr.Zero)Marshal.FreeHGlobal(attr);foreach(IntPtr h in new[]{ir,iw,orr,ow})if(h!=IntPtr.Zero)CloseHandle(h);}
  }
  void Read(){try{using(var sr=new StreamReader(output,new UTF8Encoding(false),false,4096,true)){char[] b=new char[4096];int n;while((n=sr.Read(b,0,b.Length))>0){Chunks.Enqueue(new string(b,0,n));while(Chunks.Count>2048){string x;Chunks.TryDequeue(out x);}}}}catch{}}
  public bool Running {get{return !closed&&process!=IntPtr.Zero&&WaitForSingleObject(process,0)==258;}}
  public string Drain(){var s=new StringBuilder();string x;while(Chunks.TryDequeue(out x))s.Append(x);return s.ToString();}
  public void Send(string s){if(closed)return;var b=Encoding.UTF8.GetBytes(s);input.Write(b,0,b.Length);input.Flush();}
  public void Dispose(){if(closed)return;closed=true;if(process!=IntPtr.Zero){if(WaitForSingleObject(process,0)==258)TerminateProcess(process,1);CloseHandle(process);process=IntPtr.Zero;}try{if(input!=null)input.Dispose();}catch{}IntPtr h=hp;hp=IntPtr.Zero;var o=output;var t=new Thread(delegate(){try{if(h!=IntPtr.Zero)ClosePseudoConsole(h);}catch{}finally{try{if(o!=null)o.Dispose();}catch{}}});t.IsBackground=true;t.Start();}
 }
 public sealed class Screen {
  readonly int cols,rows; readonly char[,] cells; int x,y,sx,sy; string seq=""; int mode; public Screen(int c,int r){cols=c;rows=r;cells=new char[r,c];Clear();}
  void Clear(){for(int a=0;a<rows;a++)for(int b=0;b<cols;b++)cells[a,b]=' ';x=y=0;}
  void Down(){if(++y<rows)return;for(int a=1;a<rows;a++)for(int b=0;b<cols;b++)cells[a-1,b]=cells[a,b];y=rows-1;for(int b=0;b<cols;b++)cells[y,b]=' ';}
  int N(string[] p,int i,int d){int n;return i<p.Length&&int.TryParse(p[i],out n)&&n>0?n:d;}
  void CSI(char c){string[] p=seq.TrimStart('?','>','!').Split(';');int n=N(p,0,1);switch(c){case 'H':case 'f':y=Math.Min(rows-1,n-1);x=Math.Min(cols-1,N(p,1,1)-1);break;case 'A':y=Math.Max(0,y-n);break;case 'B':y=Math.Min(rows-1,y+n);break;case 'C':x=Math.Min(cols-1,x+n);break;case 'D':x=Math.Max(0,x-n);break;case 'G':x=Math.Min(cols-1,n-1);break;case 'd':y=Math.Min(rows-1,n-1);break;case 'J':if(seq=="2"||seq=="3")Clear();else if(seq=="1"){for(int a=0;a<=y;a++)for(int b=0;b<(a==y?x+1:cols);b++)cells[a,b]=' ';}else{for(int a=y;a<rows;a++)for(int b=(a==y?x:0);b<cols;b++)cells[a,b]=' ';}break;case 'K':int start=seq=="1"||seq=="2"?0:x;int end=seq=="1"?x+1:cols;for(int b=start;b<end;b++)cells[y,b]=' ';break;case 's':sx=x;sy=y;break;case 'u':x=sx;y=sy;break;} }
  public void Feed(string s){foreach(char c in s){if(mode==3){if(c=='\a')mode=0;else if(c=='\x1b')mode=4;continue;}if(mode==4){mode=c=='\\'?0:3;continue;}if(mode==1){mode=0;if(c=='['){mode=2;seq="";}else if(c==']'){mode=3;}else if(c=='7'){sx=x;sy=y;}else if(c=='8'){x=sx;y=sy;}continue;}if(mode==2){if(c>=0x40&&c<=0x7e){CSI(c);mode=0;}else if(seq.Length<128)seq+=c;else mode=0;continue;}if(c=='\x1b'){mode=1;continue;}if(c=='\r'){x=0;continue;}if(c=='\n'){Down();continue;}if(c=='\b'){x=Math.Max(0,x-1);continue;}if(c=='\t'){x=Math.Min(cols-1,(x/8+1)*8);continue;}if(c<' ')continue;if(x>=cols){x=0;Down();}cells[y,x++]=c;}}
  public string Text(){var b=new StringBuilder();for(int a=0;a<rows;a++){var l=new StringBuilder();for(int j=0;j<cols;j++)l.Append(cells[a,j]);b.Append(l.ToString().TrimEnd());if(a<rows-1)b.AppendLine();}return b.ToString();}
 }
}
'@
# Experimental native terminal is not initialized at startup.

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="SUtility &#x00B7; Administration Studio" Width="1220" Height="790" MinWidth="640" MinHeight="480" WindowStyle="None" ResizeMode="CanResize" WindowStartupLocation="CenterScreen" Background="{DynamicResource Bg}" FontFamily="Segoe UI" FontSize="13" UseLayoutRounding="True">
 <WindowChrome.WindowChrome><WindowChrome CaptionHeight="52" ResizeBorderThickness="6" GlassFrameThickness="0" CornerRadius="0"/></WindowChrome.WindowChrome>
 <Window.Resources>
  <SolidColorBrush x:Key="Brand" Color="#91D9C5"/>
  <SolidColorBrush x:Key="Accent" Color="#7567DD"/>
  <SolidColorBrush x:Key="Bg" Color="#10131B"/>
  <SolidColorBrush x:Key="Panel" Color="#151A25"/>
  <SolidColorBrush x:Key="Card" Color="#1C2330"/>
  <SolidColorBrush x:Key="Line" Color="#2B3545"/>
  <SolidColorBrush x:Key="Text" Color="#F5F8FC"/>
  <SolidColorBrush x:Key="Muted" Color="#ADB5C5"/>
  <SolidColorBrush x:Key="Hover" Color="#303549"/>
  <LinearGradientBrush x:Key="HeroGradient" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#292847" Offset="0"/><GradientStop Color="#393360" Offset="0.45"/><GradientStop Color="#584C89" Offset="1"/></LinearGradientBrush>
  <Style TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource Text}"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
  <Style TargetType="Border" x:Key="GlassCard"><Setter Property="Background" Value="{DynamicResource Card}"/><Setter Property="BorderBrush" Value="{DynamicResource Line}"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="12"/></Style>
  <Style TargetType="Button">
   <Setter Property="Foreground" Value="{DynamicResource Text}"/>
   <Setter Property="Background" Value="{DynamicResource Card}"/>
   <Setter Property="BorderThickness" Value="0"/>
   <Setter Property="Padding" Value="11,6"/>
   <Setter Property="Cursor" Value="Hand"/>
   <Setter Property="FontSize" Value="13"/>
   <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="HorizontalContentAlignment" Value="Center"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="Button">
      <Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="{DynamicResource Line}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}" SnapsToDevicePixels="True" RenderTransformOrigin="0.5,0.5">
       <Border.RenderTransform><ScaleTransform/></Border.RenderTransform>
       <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center" RecognizesAccessKey="True"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="{DynamicResource Hover}"/><Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
       <Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="RenderTransform"><Setter.Value><ScaleTransform ScaleX="0.98" ScaleY="0.98"/></Setter.Value></Setter></Trigger>
       <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.45"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style TargetType="TextBox">
   <Setter Property="Background" Value="{DynamicResource Panel}"/>
   <Setter Property="Foreground" Value="{DynamicResource Text}"/>
   <Setter Property="BorderBrush" Value="{DynamicResource Line}"/>
   <Setter Property="BorderThickness" Value="1"/>
   <Setter Property="Padding" Value="10,5"/>
   <Setter Property="CaretBrush" Value="{DynamicResource Text}"/><Setter Property="VerticalContentAlignment" Value="Center"/>
   <Setter Property="FontSize" Value="13"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="TextBox">
      <Border x:Name="Field" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8">
       <ScrollViewer x:Name="PART_ContentHost" Margin="0" VerticalAlignment="Stretch" HorizontalScrollBarVisibility="{TemplateBinding HorizontalScrollBarVisibility}" VerticalScrollBarVisibility="{TemplateBinding VerticalScrollBarVisibility}"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Field" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style TargetType="PasswordBox">
   <Setter Property="Background" Value="{DynamicResource Panel}"/>
   <Setter Property="Foreground" Value="{DynamicResource Text}"/>
   <Setter Property="BorderBrush" Value="{DynamicResource Line}"/>
   <Setter Property="BorderThickness" Value="1"/>
   <Setter Property="Padding" Value="10,5"/>
   <Setter Property="FontSize" Value="13"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="PasswordBox">
      <Border x:Name="Field" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8">
       <ScrollViewer x:Name="PART_ContentHost" Margin="0" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Field" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style TargetType="DataGridColumnHeader"><Setter Property="Background" Value="{DynamicResource Panel}"/><Setter Property="Foreground" Value="{DynamicResource Muted}"/><Setter Property="Padding" Value="10,8"/><Setter Property="FontSize" Value="12"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="BorderBrush" Value="{DynamicResource Line}"/><Setter Property="BorderThickness" Value="0,0,0,1"/></Style>
  <Style TargetType="DataGridCell"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="DataGridCell"><Border Background="{TemplateBinding Background}" Padding="9,0"><ContentPresenter VerticalAlignment="Center"/></Border></ControlTemplate></Setter.Value></Setter><Setter Property="Foreground" Value="{DynamicResource Text}"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="8,4"/><Style.Triggers><Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="{DynamicResource Hover}"/><Setter Property="Foreground" Value="{DynamicResource Text}"/></Trigger></Style.Triggers></Style>
  <Style TargetType="DataGridRow"><Setter Property="Foreground" Value="{DynamicResource Text}"/><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource Hover}"/></Trigger></Style.Triggers></Style>

  <Style x:Key="StudioNav" TargetType="Button">
   <Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="Transparent"/><Setter Property="Height" Value="34"/><Setter Property="Margin" Value="0,1"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" CornerRadius="7" Background="{TemplateBinding Background}" Padding="12,0"><ContentPresenter VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#3A3659"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="IconButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="Width" Value="32"/><Setter Property="Height" Value="30"/><Setter Property="Padding" Value="0"/><Setter Property="Margin" Value="2,0"/><Setter Property="VerticalAlignment" Value="Center"/></Style>
  <Style x:Key="CaptionButton" TargetType="Button">
   <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
   <Setter Property="FontSize" Value="10.5"/>
   <Setter Property="Foreground" Value="{DynamicResource Muted}"/>
   <Setter Property="Background" Value="Transparent"/>
   <Setter Property="BorderThickness" Value="0"/>
   <Setter Property="Width" Value="36"/>
   <Setter Property="Height" Value="30"/>
   <Setter Property="Margin" Value="1,0"/>
   <Setter Property="Cursor" Value="Hand"/>
   <Setter Property="VerticalAlignment" Value="Center"/>
   <Setter Property="Focusable" Value="False"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="Button">
      <Border x:Name="CB" Background="{TemplateBinding Background}" CornerRadius="7" SnapsToDevicePixels="True">
       <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="CB" Property="Background" Value="{DynamicResource Hover}"/><Setter Property="Foreground" Value="{DynamicResource Text}"/></Trigger>
       <Trigger Property="IsPressed" Value="True"><Setter TargetName="CB" Property="Opacity" Value="0.8"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style x:Key="CloseCaptionButton" TargetType="Button">
   <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
   <Setter Property="FontSize" Value="10.5"/>
   <Setter Property="Foreground" Value="{DynamicResource Muted}"/>
   <Setter Property="Background" Value="Transparent"/>
   <Setter Property="BorderThickness" Value="0"/>
   <Setter Property="Width" Value="36"/>
   <Setter Property="Height" Value="30"/>
   <Setter Property="Margin" Value="1,0,0,0"/>
   <Setter Property="Cursor" Value="Hand"/>
   <Setter Property="VerticalAlignment" Value="Center"/>
   <Setter Property="Focusable" Value="False"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="Button">
      <Border x:Name="CB" Background="{TemplateBinding Background}" CornerRadius="7" SnapsToDevicePixels="True">
       <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="CB" Property="Background" Value="#E81123"/><Setter Property="Foreground" Value="White"/></Trigger>
       <Trigger Property="IsPressed" Value="True"><Setter TargetName="CB" Property="Background" Value="#C50F1F"/><Setter Property="Foreground" Value="White"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="Background" Value="{DynamicResource Accent}"/><Setter Property="Foreground" Value="White"/><Setter Property="Padding" Value="15,7"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Primary" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Primary" Property="Background" Value="#513BA8"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Primary" Property="Opacity" Value=".55"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="StudioMenu" TargetType="ContextMenu">
   <Setter Property="Background" Value="{DynamicResource Card}"/>
   <Setter Property="Foreground" Value="{DynamicResource Text}"/>
   <Setter Property="BorderBrush" Value="{DynamicResource Line}"/>
   <Setter Property="BorderThickness" Value="1"/>
   <Setter Property="HasDropShadow" Value="False"/>
   <Setter Property="VerticalOffset" Value="4"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="ContextMenu">
      <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10" Padding="5" Margin="6" MinWidth="180" SnapsToDevicePixels="True">
       <Border.Effect><DropShadowEffect Color="Black" BlurRadius="16" ShadowDepth="3" Opacity="0.24"/></Border.Effect>
       <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Cycle"/>
      </Border>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style x:Key="StudioMenuItem" TargetType="MenuItem">
   <Setter Property="Foreground" Value="{DynamicResource Text}"/>
   <Setter Property="Background" Value="Transparent"/>
   <Setter Property="FontSize" Value="13"/>
   <Setter Property="Padding" Value="11,7"/>
   <Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="MenuItem">
      <Border x:Name="ItemBorder" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}" Margin="0,1" SnapsToDevicePixels="True">
       <ContentPresenter ContentSource="Header" VerticalAlignment="Center" RecognizesAccessKey="True"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="ItemBorder" Property="Background" Value="{DynamicResource Hover}"/></Trigger>
       <Trigger Property="IsPressed" Value="True"><Setter TargetName="ItemBorder" Property="Background" Value="{DynamicResource Accent}"/><Setter Property="Foreground" Value="White"/></Trigger>
       <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
  <Style TargetType="ContextMenu" BasedOn="{StaticResource StudioMenu}"/>
  <Style TargetType="MenuItem" BasedOn="{StaticResource StudioMenuItem}"/>
<Style x:Key="ViewSelector" TargetType="ComboBox">
 <Setter Property="Foreground" Value="{DynamicResource Text}"/><Setter Property="Background" Value="{DynamicResource Card}"/>
 <Setter Property="ItemContainerStyle"><Setter.Value><Style TargetType="ComboBoxItem">
  <Setter Property="Padding" Value="11,7"/><Setter Property="Foreground" Value="{DynamicResource Text}"/><Setter Property="Background" Value="Transparent"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem"><Border x:Name="Item" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}" Margin="0,1" SnapsToDevicePixels="True"><ContentPresenter VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Item" Property="Background" Value="{DynamicResource Hover}"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Item" Property="Background" Value="{DynamicResource Hover}"/><Setter Property="FontWeight" Value="SemiBold"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
 </Style></Setter.Value></Setter>
 <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
  <Grid><ToggleButton Focusable="False" ClickMode="Press" Cursor="Hand" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}">
   <ToggleButton.Template><ControlTemplate TargetType="ToggleButton"><Border x:Name="Edge" Background="{DynamicResource Panel}" BorderBrush="{DynamicResource Line}" BorderThickness="1" CornerRadius="8" SnapsToDevicePixels="True"/><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Edge" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger><Trigger Property="IsChecked" Value="True"><Setter TargetName="Edge" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></ToggleButton.Template>
  </ToggleButton>
  <DockPanel IsHitTestVisible="False" Margin="10,0" VerticalAlignment="Center"><TextBlock DockPanel.Dock="Right" Text="&#xE70D;" FontFamily="Segoe MDL2 Assets" FontSize="10" Margin="10,0,0,0" VerticalAlignment="Center" Foreground="{DynamicResource Muted}"/><ContentPresenter Content="{TemplateBinding SelectionBoxItem}" VerticalAlignment="Center"/></DockPanel>
  <Popup x:Name="PART_Popup" Placement="Bottom" VerticalOffset="4" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Focusable="False"><Border Background="{DynamicResource Card}" BorderBrush="{DynamicResource Line}" BorderThickness="1" CornerRadius="10" Padding="5" Margin="6" MinWidth="{Binding ActualWidth,RelativeSource={RelativeSource TemplatedParent}}" SnapsToDevicePixels="True"><Border.Effect><DropShadowEffect Color="Black" BlurRadius="16" ShadowDepth="3" Opacity="0.24"/></Border.Effect><ScrollViewer MaxHeight="300"><ItemsPresenter KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer></Border></Popup></Grid>
 </ControlTemplate></Setter.Value></Setter>
</Style>
<Style x:Key="CellStatus" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource Muted}"/><Setter Property="FontWeight" Value="SemiBold"/>
 <Style.Triggers>
  <DataTrigger Binding="{Binding [Status]}" Value="Enabled"><Setter Property="Foreground" Value="{DynamicResource Positive}"/></DataTrigger>
  <DataTrigger Binding="{Binding [Status]}" Value="Running"><Setter Property="Foreground" Value="{DynamicResource Positive}"/></DataTrigger>
  <DataTrigger Binding="{Binding [Status]}" Value="Up"><Setter Property="Foreground" Value="{DynamicResource Positive}"/></DataTrigger>
 </Style.Triggers>
</Style>
<Style x:Key="CellRole" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource Text}"/>
 <Style.Triggers><DataTrigger Binding="{Binding [Role]}" Value="Administrator"><Setter Property="Foreground" Value="{DynamicResource Brand}"/><Setter Property="FontWeight" Value="SemiBold"/></DataTrigger></Style.Triggers>
</Style>

 </Window.Resources>
<Border x:Name="WindowFrame" Background="{DynamicResource Bg}" BorderBrush="{DynamicResource Line}" BorderThickness="1">
<Grid Background="{DynamicResource Bg}">
 <Grid.ColumnDefinitions><ColumnDefinition x:Name="SidebarColumn" Width="216"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
 <Border Background="#15172B" ClipToBounds="True">
  <Grid Margin="12,20,12,14">
   <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
   <DockPanel Margin="6,0,0,23">
    <Border Width="38" Height="38" Background="#7559E8" CornerRadius="11" Margin="0,0,11,0"><Viewbox Margin="8"><Path Data="M3,16 L11,3 18,3 10,16 Z M10,20 L18,7 24,7 16,20 Z" Fill="White"/></Viewbox></Border>
    <StackPanel><TextBlock Text="SUtility" FontSize="22" FontWeight="Bold" Foreground="White"/><TextBlock Text="Administration Studio" Foreground="#BEC0DA" FontSize="11"/></StackPanel>
   </DockPanel>
   <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel x:Name="Nav"/></ScrollViewer>
   <StackPanel Grid.Row="2"><Border Height="1" Background="#373951" Margin="3,8,3,12"/><DockPanel Margin="6,0">
    <Border Background="#35314F" Width="30" Height="30" CornerRadius="8" Margin="0,0,10,0"><TextBlock Text="&#xE77B;" FontFamily="Segoe MDL2 Assets" Foreground="#D4CAFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <StackPanel><TextBlock x:Name="Operator" FontWeight="SemiBold" Foreground="White" FontSize="12" TextTrimming="CharacterEllipsis" TextWrapping="NoWrap"/><TextBlock x:Name="Privilege" Foreground="#BDBED5" FontSize="11"/></StackPanel>
   </DockPanel></StackPanel>
  </Grid>
 </Border>
 <Grid Grid.Column="1">
  <Grid.RowDefinitions><RowDefinition Height="52"/><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="30"/></Grid.RowDefinitions>
  <Border Background="{DynamicResource Panel}" BorderBrush="{DynamicResource Line}" BorderThickness="0,0,0,1" Padding="17,0,10,0">
   <DockPanel LastChildFill="True">
    <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="Elevate" Content="Run as administrator" Margin="0,0,7,0" WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="Theme" Style="{StaticResource IconButton}" ToolTip="Change appearance" WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="Motion" Style="{StaticResource IconButton}" Content="&#xE916;" ToolTip="Toggle animations" WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="Help" Style="{StaticResource IconButton}" Content="&#xE946;" ToolTip="About SUtility" WindowChrome.IsHitTestVisibleInChrome="True"/><Border Width="1" Height="18" Background="{DynamicResource Line}" Margin="8,0,6,0" VerticalAlignment="Center"/><Button x:Name="MinWindow" Style="{StaticResource CaptionButton}" Content="&#xE921;" ToolTip="Minimize" WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="MaxWindow" Style="{StaticResource CaptionButton}" Content="&#xE922;" ToolTip="Maximize" WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="CloseWindow" Style="{StaticResource CloseCaptionButton}" Content="&#xE8BB;" ToolTip="Close" WindowChrome.IsHitTestVisibleInChrome="True"/></StackPanel>
    <Button x:Name="CollapseNav" Content="&#xE700;" Style="{StaticResource IconButton}" ToolTip="Toggle navigation" WindowChrome.IsHitTestVisibleInChrome="True"/>
    <TextBlock x:Name="Crumb" Margin="10,0" FontSize="12" VerticalAlignment="Center" Foreground="{DynamicResource Muted}"/>
   </DockPanel>
  </Border>
  <StackPanel Grid.Row="1" Margin="26,17,26,15"><TextBlock x:Name="PageTitle" FontSize="29" FontWeight="SemiBold"/><TextBlock x:Name="PageSubtitle" FontSize="13" Margin="0,3,0,0" Foreground="{DynamicResource Muted}"/></StackPanel>
  <Grid Grid.Row="2" Margin="26,0,24,12">
   <ScrollViewer x:Name="Overview" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
    <StackPanel Margin="0,0,4,0">
     <Border CornerRadius="14" Padding="22,16" ClipToBounds="True" Background="{StaticResource HeroGradient}">
      <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
       <StackPanel VerticalAlignment="Center"><StackPanel Orientation="Horizontal"><Ellipse Width="7" Height="7" Fill="#94EAC8" Margin="0,0,7,0"/><TextBlock Text="LOCAL DEVICE" FontSize="10" FontWeight="Bold" Foreground="#DBD9FF"/></StackPanel><TextBlock x:Name="OverviewPC" FontSize="27" FontWeight="SemiBold" Foreground="White" Margin="0,5,0,2"/><TextBlock x:Name="OverviewOS" FontSize="13" Foreground="#EBE8FF" Text="Reading Windows edition&#x2026;"/></StackPanel>
       <Viewbox Grid.Column="1" Width="147" Height="86" IsHitTestVisible="False"><Canvas Width="188" Height="108">
        <Path Stroke="#9891E8" StrokeThickness="1.3" Data="M0,52 H38 L55,35 H68 M0,73 H28 L53,48 H68 M31,94 L59,66 H68 M42,10 L61,26 H68 M109,29 H135 L155,9 H183 M115,46 H152 L170,28 H185 M116,62 H142 L165,85 H187 M103,82 V92 L117,106 M82,21 V8 M94,21 V3"/>
        <Path Stroke="#B5AEFF" StrokeThickness="1.8" Data="M62,29 L90,14 125,32 V71 L96,89 62,70 Z M62,29 L96,48 125,32 M96,48 V89"/>
        <Path Fill="#8B74E7" Stroke="#DFD7FF" StrokeThickness="1.5" Data="M72,34 L91,24 114,36 95,48 Z M72,40 L91,51 V72 L72,61 Z M99,51 L116,40 V60 L99,71 Z"/>
        <Ellipse Canvas.Left="25" Canvas.Top="90" Width="6" Height="6" Fill="#A9A4F6"/><Ellipse Canvas.Left="152" Canvas.Top="6" Width="5" Height="5" Fill="#CAF3E3"/>
       </Canvas></Viewbox>
      </Grid>
     </Border>
     <UniformGrid x:Name="Metrics" Columns="3" Margin="0,12,-8,0">
      <Border Style="{StaticResource GlassCard}" Margin="0,0,8,2" Padding="14,11"><StackPanel><StackPanel Orientation="Horizontal"><TextBlock FontFamily="Segoe MDL2 Assets" Text="&#xE950;" Foreground="{DynamicResource Brand}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="Processor" Foreground="{DynamicResource Muted}" FontSize="12"/></StackPanel><TextBlock x:Name="OverviewCPU" Text="Reading&#x2026;" FontSize="15" FontWeight="SemiBold" Margin="0,6,0,0"/></StackPanel></Border>
<Border Style="{StaticResource GlassCard}" Margin="0,0,8,2" Padding="14,11"><StackPanel><StackPanel Orientation="Horizontal"><TextBlock FontFamily="Segoe MDL2 Assets" Text="&#xE964;" Foreground="{DynamicResource Brand}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="Memory in use" Foreground="{DynamicResource Muted}" FontSize="12"/></StackPanel><TextBlock x:Name="OverviewRAM" Text="Reading&#x2026;" FontSize="21" FontWeight="SemiBold" Margin="0,6,0,0"/><ProgressBar x:Name="MemoryMeter" Height="4" BorderThickness="0" Margin="0,8,0,0" Foreground="{DynamicResource Accent}" Background="{DynamicResource Line}" Maximum="100"/></StackPanel></Border>
<Border Style="{StaticResource GlassCard}" Margin="0,0,8,2" Padding="14,11"><StackPanel><StackPanel Orientation="Horizontal"><TextBlock FontFamily="Segoe MDL2 Assets" Text="&#xE823;" Foreground="{DynamicResource Brand}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="Uptime" Foreground="{DynamicResource Muted}" FontSize="12"/></StackPanel><TextBlock x:Name="OverviewUptime" Text="Reading&#x2026;" FontSize="21" FontWeight="SemiBold" Margin="0,6,0,0"/></StackPanel></Border>
     </UniformGrid>
     <DockPanel Margin="1,16,0,10"><Button x:Name="RefreshOverview" DockPanel.Dock="Right" Content="Refresh"/><TextBlock Text="Device details" FontSize="17" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel>
     <UniformGrid x:Name="OverviewDetails" Columns="2"/>
     <TextBlock x:Name="OverviewStatus" FontSize="11" Foreground="{DynamicResource Muted}" Margin="3,5"/>
    </StackPanel>
   </ScrollViewer>
   <Grid x:Name="AdminPage" Visibility="Collapsed">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <UniformGrid Columns="3" x:Name="SummaryCards" Margin="0,0,-8,0"/>
    <WrapPanel Grid.Row="1" Margin="0,12,0,12"><Button x:Name="PrimaryAction" Style="{StaticResource PrimaryButton}" Margin="0,2,8,2"/><Button x:Name="SecondaryAction" Margin="0,2,8,2"/><Button x:Name="MoreActions" Content="More actions  &#x25BE;" Margin="0,2,8,2"/><Button x:Name="SettingsAction" Margin="0,2,0,2"/></WrapPanel>
    <Border Grid.Row="2" Style="{StaticResource GlassCard}" ClipToBounds="True">
     <Grid Margin="1"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <WrapPanel Margin="14,12"><ComboBox x:Name="ViewChoice" Style="{StaticResource ViewSelector}" MinWidth="150" Height="32" VerticalContentAlignment="Center" Margin="0,2,8,2" ToolTip="Inventory view"/>
       <Grid Width="156" Margin="0,2,8,2"><TextBox Height="32" x:Name="RecordFilter" ToolTip="Filter visible records" Padding="8,5"/><TextBlock x:Name="FilterHint" Margin="9,0" VerticalAlignment="Center" IsHitTestVisible="False" Foreground="{DynamicResource Muted}" Text="Filter records&#x2026;"/></Grid>
       <Button x:Name="RefreshList" Margin="0,2" Content="Refresh"/>
      </WrapPanel>
      <Grid Grid.Row="1"><DataGrid x:Name="ResultGrid" IsReadOnly="True" CanUserAddRows="False" CanUserDeleteRows="False" CanUserReorderColumns="True" SelectionUnit="FullRow" SelectionMode="Single" HeadersVisibility="Column" Background="{DynamicResource Card}" Foreground="{DynamicResource Text}" RowBackground="{DynamicResource Card}" AlternatingRowBackground="{DynamicResource Panel}" BorderThickness="0" GridLinesVisibility="None" RowHeight="36" ColumnWidth="SizeToCells" MinColumnWidth="100" MaxColumnWidth="370" ScrollViewer.HorizontalScrollBarVisibility="Auto"/>
       <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" Margin="20,8">
        <TextBlock x:Name="AdminOutput" TextAlignment="Center" Foreground="{DynamicResource Muted}"/>
        <Button x:Name="ReadElevate" Content="Reopen as administrator" HorizontalAlignment="Center" Margin="0,8,0,0" Visibility="Collapsed"/></StackPanel></Grid>
      <Border Grid.Row="2" BorderThickness="0,1,0,0" BorderBrush="{DynamicResource Line}" Padding="14,9"><DockPanel><TextBlock x:Name="ResultCount" DockPanel.Dock="Right" Foreground="{DynamicResource Muted}" FontSize="11"/><TextBlock x:Name="ResultHeading" FontWeight="SemiBold" FontSize="12"/></DockPanel></Border>
     </Grid>
    </Border>
   </Grid>
   <Grid x:Name="Library" Visibility="Collapsed"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <DockPanel Margin="0,0,3,14"><TextBlock x:Name="Count" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="16,0,4,0" Foreground="{DynamicResource Muted}"/><Grid><TextBox x:Name="Search" Height="36" ToolTip="Search utilities (Ctrl+K)"/><TextBlock x:Name="SearchHint" Text="Search utilities or publishers     Ctrl+K" Margin="11,0" VerticalAlignment="Center" Foreground="{DynamicResource Muted}" IsHitTestVisible="False"/></Grid></DockPanel>
    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><UniformGrid x:Name="Cards" Columns="2" VerticalAlignment="Top"/></ScrollViewer>
   </Grid>
        <Grid x:Name="Terminal" Visibility="Collapsed">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Border Style="{StaticResource GlassCard}" Padding="16" Margin="0,0,0,12">
       <StackPanel><TextBlock x:Name="SessionTitle" Text="No active session" FontSize="16" FontWeight="SemiBold" Margin="0,0,0,8"/><WrapPanel>
       <Button x:Name="BeginShell" Style="{StaticResource PrimaryButton}" Content="Start local session" Margin="0,2,8,2"/>
       <Button x:Name="External" Content="External PowerShell" Margin="0,2,8,2"/><Button x:Name="Copy" Content="Copy screen" Margin="0,2,8,2"/><Button x:Name="Stop" Content="Stop session" Margin="0,2,0,2"/></WrapPanel></StackPanel>
      </Border>
      <Border Grid.Row="1" Background="#070D17" CornerRadius="18" BorderBrush="#162238" BorderThickness="1" Padding="14">
       <TextBox x:Name="Console" Background="#070D17" Foreground="#D8E6FA" FontFamily="Consolas" FontSize="12.4" BorderThickness="0" Padding="0" IsReadOnly="True" AcceptsReturn="True" TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Text="Start a local session to open Windows PowerShell here."/>
      </Border>
      <TextBlock Grid.Row="2" x:Name="TerminalStatus" Foreground="{DynamicResource Muted}" Margin="0,10,0,0" Text="Click inside the terminal to type. Ctrl+Shift+C copies and Ctrl+Shift+V pastes."/>
     </Grid>

        <Grid x:Name="Activity" Visibility="Collapsed">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <Border Style="{StaticResource GlassCard}" Padding="16" Margin="0,0,0,12">
       <StackPanel>
        <TextBlock Text="Launcher diagnostics" FontSize="18" FontWeight="SemiBold"/>
        <TextBlock Text="Check local console launch and input, or open the activity log folder." Foreground="{DynamicResource Muted}" Margin="0,4,0,12" TextWrapping="Wrap"/>
        <WrapPanel>
         <Button x:Name="TestPS" Content="Test PowerShell" Margin="0,0,8,8"/>
         <Button x:Name="TestCMD" Content="Test CMD" Margin="0,0,8,8"/>
         <Button x:Name="TestEncoded" Content="Test encoded PowerShell" Margin="0,0,8,8"/>
         <Button x:Name="TestEmbedded" Content="Test embedded terminal" Margin="0,0,8,8"/>
         <Button x:Name="OpenLog" Content="Open log folder" Margin="0,0,8,8"/>
        </WrapPanel>
       </StackPanel>
      </Border>
      <Border Grid.Row="1" Style="{StaticResource GlassCard}" Padding="0">
       <TextBox x:Name="Log" IsReadOnly="True" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap" FontFamily="Consolas" BorderThickness="0" Background="Transparent" Padding="16"/>
      </Border>
     </Grid>

  </Grid>
  <Border Grid.Row="3" BorderBrush="{DynamicResource Line}" BorderThickness="0,1,0,0" Padding="18,0" Background="{DynamicResource Panel}"><DockPanel><TextBlock DockPanel.Dock="Right" Text="Built by: Salman" FontSize="11" Foreground="{DynamicResource Muted}" VerticalAlignment="Center"/><TextBlock x:Name="Status" FontSize="11" Foreground="{DynamicResource Muted}" TextTrimming="CharacterEllipsis" TextWrapping="NoWrap" VerticalAlignment="Center"/></DockPanel></Border>
 </Grid>
</Grid>
</Border>
</Window>

'@

$window=[Windows.Markup.XamlReader]::Parse($xaml)
$workArea=[Windows.SystemParameters]::WorkArea
$window.MinWidth=[Math]::Min($window.MinWidth,$workArea.Width)
$window.MinHeight=[Math]::Min($window.MinHeight,$workArea.Height)
$window.Width=[Math]::Min($window.Width,$workArea.Width)
$window.Height=[Math]::Min($window.Height,$workArea.Height)
$ui=@{}
foreach ($match in [regex]::Matches($xaml,'x:Name="(\w+)"')) {
    $control=$window.FindName($match.Groups[1].Value)
    if ($null -ne $control) { $ui[$match.Groups[1].Value]=$control }
}
$ui.MinWindow.Add_Click({ $window.WindowState='Minimized' })
$ui.MaxWindow.Add_Click({ $window.WindowState=if ($window.WindowState -eq 'Maximized') {'Normal'} else {'Maximized'} })
$ui.CloseWindow.Add_Click({ $window.Close() })
$window.Add_StateChanged({
    $max=($window.WindowState -eq 'Maximized')
    $ui.MaxWindow.Content=if ($max) { [string][char]0xE923 } else { [string][char]0xE922 }
    $ui.MaxWindow.ToolTip=if ($max) { 'Restore' } else { 'Maximize' }
    $ui.WindowFrame.BorderThickness=if ($max) { [Windows.Thickness]::new(0) } else { [Windows.Thickness]::new(1) }
    $ui.WindowFrame.Padding=if ($max) { [Windows.Thickness]::new(7) } else { [Windows.Thickness]::new(0) }
})

function Brush([string]$hex){ [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($hex)) }
function Text([string]$s,[double]$size=13,[string]$resource='Text'){ $t=New-Object Windows.Controls.TextBlock; $t.Text=$s;$t.FontSize=$size;$t.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty,$resource);$t.TextWrapping='Wrap';return $t }
function Button([string]$s){$b=New-Object Windows.Controls.Button;$b.Content=$s;return $b}
$logDir=Join-Path $env:LOCALAPPDATA 'SUtility';$logPath=Join-Path $logDir 'activity.log'
try{[void][IO.Directory]::CreateDirectory($logDir)}catch{}
function Log([string]$s){try{[IO.File]::AppendAllText($logPath,((Get-Date -Format 'yyyy-MM-dd HH:mm:ss')+' '+$s+[Environment]::NewLine))}catch{};$ui.Log.AppendText(('[{0:HH:mm:ss}] {1}' -f (Get-Date),$s)+[Environment]::NewLine);$ui.Log.ScrollToEnd();$ui.Status.Text=$s}
function Fade($element){if($state.Animations){$a=New-Object Windows.Media.Animation.DoubleAnimation;$a.From=0;$a.To=1;$a.Duration=[Windows.Duration]::new([TimeSpan]::FromMilliseconds(155));$element.BeginAnimation([Windows.UIElement]::OpacityProperty,$a);$tr=New-Object Windows.Media.TranslateTransform;$element.RenderTransform=$tr;$slide=New-Object Windows.Media.Animation.DoubleAnimation;$slide.From=5;$slide.To=0;$slide.Duration=[Windows.Duration]::new([TimeSpan]::FromMilliseconds(190));$ease=New-Object Windows.Media.Animation.CubicEase;$ease.EasingMode='EaseOut';$slide.EasingFunction=$ease;$tr.BeginAnimation([Windows.Media.TranslateTransform]::YProperty,$slide)}}

function Resolve-PowerShell {
 $candidates=@()
 if([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess){$candidates+=(Join-Path $env:SystemRoot 'Sysnative\WindowsPowerShell\v1.0\powershell.exe')}
 $candidates+=(Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
 $candidates+=(Join-Path $PSHOME 'powershell.exe')
 $candidates+=@(Get-Command powershell.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
 foreach($candidate in $candidates){if($candidate -and [IO.File]::Exists($candidate)){return $candidate}}
 throw 'Windows PowerShell executable not found. Contact your system administrator.'
}
function Show-LaunchError([string]$message){
 $dialog=[Windows.Window]::new()
 $dialog.Title='SUtility | Operation failed'
 $dialog.Owner=$window
 $dialog.WindowStartupLocation='CenterOwner'
 $dialog.Width=[Math]::Min(538,[Windows.SystemParameters]::WorkArea.Width)
 $dialog.MaxHeight=[Math]::Min(540,[Windows.SystemParameters]::WorkArea.Height)
 $dialog.SizeToContent='Height'
 $dialog.ResizeMode='NoResize'
 $dialog.WindowStyle='None'
 $dialog.AllowsTransparency=$true
 $dialog.Background=[Windows.Media.Brushes]::Transparent
 $dialog.ShowInTaskbar=$false
 $dialog.Resources.MergedDictionaries.Add($window.Resources)
 $dialog.FontFamily=$window.FontFamily
 $outer=[Windows.Controls.Border]::new()
 $outer.Margin=[Windows.Thickness]::new(14)
 $outer.CornerRadius=[Windows.CornerRadius]::new(14)
 $outer.Background=$window.Resources['Card']
 $outer.BorderBrush=$window.Resources['Line']
 $outer.BorderThickness=[Windows.Thickness]::new(1)
 $outer.Padding=[Windows.Thickness]::new(22,18,22,18)
 $shadow=New-Object Windows.Media.Effects.DropShadowEffect
 $shadow.Color=[Windows.Media.Colors]::Black;$shadow.BlurRadius=22;$shadow.ShadowDepth=4;$shadow.Opacity=if ($state.Dark) { 0.5 } else { 0.2 }
 $outer.Effect=$shadow
 $panel=[Windows.Controls.StackPanel]::new()
 $outer.Child=$panel
 $head=[Windows.Controls.DockPanel]::new()
 $head.Background=[Windows.Media.Brushes]::Transparent
 $head.Add_MouseLeftButtonDown({param($s,$e) try { $dialog.DragMove() } catch {} }.GetNewClosure())
 $closeBtn=Button ([string][char]0xE8BB)
 $closeBtn.Style=$window.Resources['IconButton']
 $closeBtn.Focusable=$false
 $closeBtn.Add_Click({ $dialog.Close() }.GetNewClosure())
 [Windows.Controls.DockPanel]::SetDock($closeBtn,'Right')
 [void]$head.Children.Add($closeBtn)
 $badge=[Windows.Controls.Border]::new()
 $badge.Width=36;$badge.Height=36;$badge.CornerRadius=[Windows.CornerRadius]::new(10)
 $badge.Background=$window.Resources['Panel'];$badge.BorderBrush=$window.Resources['Line'];$badge.BorderThickness=[Windows.Thickness]::new(1);$badge.Margin=[Windows.Thickness]::new(0,0,12,0)
 $glyph=Text ([string][char]0xE783) 18
 $glyph.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets');$glyph.Foreground=Brush '#F87171';$glyph.HorizontalAlignment='Center';$glyph.VerticalAlignment='Center'
 $badge.Child=$glyph
 [void]$head.Children.Add($badge)
 $heading=Text 'Operation could not complete' 17
 $heading.FontWeight='SemiBold';$heading.VerticalAlignment='Center'
 [void]$head.Children.Add($heading)
 [void]$panel.Children.Add($head)
 $details=[Windows.Controls.TextBox]::new()
 $details.Text=$message+"`n`nDiagnostic log: $logPath"
 $details.IsReadOnly=$true;$details.TextWrapping='Wrap';$details.MaxHeight=240;$details.VerticalScrollBarVisibility='Auto';$details.Padding=[Windows.Thickness]::new(10,8,10,8);$details.Margin=[Windows.Thickness]::new(0,14,0,16)
 [void]$panel.Children.Add($details)
 $ok=Button 'Close'
 $ok.Style=$window.Resources['PrimaryButton'];$ok.MinWidth=84;$ok.IsDefault=$true;$ok.IsCancel=$true;$ok.HorizontalAlignment='Right'
 $ok.Add_Click({ $dialog.Close() }.GetNewClosure())
 [void]$panel.Children.Add($ok)
 $dialog.Content=$outer
 [void]$dialog.ShowDialog()
}
function Confirm-StudioDialog([string]$title,[string]$message,[string]$glyphHex='E946',[string]$glyphColor='',[Windows.Window]$ownerWindow=$null) {
 $dialog=[Windows.Window]::new()
 $dialog.Owner=if ($null -ne $ownerWindow) { $ownerWindow } else { $window }
 $dialog.Title=$title
 $dialog.Width=[Math]::Min(410,[Windows.SystemParameters]::WorkArea.Width)
 $dialog.SizeToContent='Height'
 $dialog.ResizeMode='NoResize'
 $dialog.WindowStyle='None'
 $dialog.AllowsTransparency=$true
 $dialog.Background=[Windows.Media.Brushes]::Transparent
 $dialog.WindowStartupLocation='CenterOwner'
 $dialog.ShowInTaskbar=$false
 $dialog.Resources.MergedDictionaries.Add($window.Resources)
 $dialog.FontFamily=$window.FontFamily
 $outer=[Windows.Controls.Border]::new()
 $outer.Margin=[Windows.Thickness]::new(14)
 $outer.CornerRadius=[Windows.CornerRadius]::new(14)
 $outer.Background=$window.Resources['Card']
 $outer.BorderBrush=$window.Resources['Line']
 $outer.BorderThickness=[Windows.Thickness]::new(1)
 $outer.Padding=[Windows.Thickness]::new(22,18,22,18)
 $shadow=New-Object Windows.Media.Effects.DropShadowEffect
 $shadow.Color=[Windows.Media.Colors]::Black
 $shadow.BlurRadius=22
 $shadow.ShadowDepth=4
 $shadow.Opacity=if ($state.Dark) { 0.5 } else { 0.2 }
 $outer.Effect=$shadow
 $outer.Add_MouseLeftButtonDown({param($s,$e) try { $dialog.DragMove() } catch {} }.GetNewClosure())
 $stack=[Windows.Controls.StackPanel]::new()
 $outer.Child=$stack
 $head=[Windows.Controls.DockPanel]::new()
 $badge=[Windows.Controls.Border]::new()
 $badge.Width=36;$badge.Height=36;$badge.CornerRadius=[Windows.CornerRadius]::new(10)
 $badge.Background=$window.Resources['Panel']
 $badge.BorderBrush=$window.Resources['Line']
 $badge.BorderThickness=[Windows.Thickness]::new(1)
 $badge.Margin=[Windows.Thickness]::new(0,0,12,0)
 $glyph=Text ([string][char][Convert]::ToInt32($glyphHex,16)) 18
 $glyph.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets')
 if ($glyphColor) { $glyph.Foreground=Brush $glyphColor } else { $glyph.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty,'Brand') }
 $glyph.HorizontalAlignment='Center';$glyph.VerticalAlignment='Center'
 $badge.Child=$glyph
 [void]$head.Children.Add($badge)
 $t=Text $title 16
 $t.FontWeight='SemiBold'
 $t.VerticalAlignment='Center'
 [void]$head.Children.Add($t)
 [void]$stack.Children.Add($head)
 $msg=Text $message 13 'Muted'
 $msg.Margin=[Windows.Thickness]::new(0,12,0,18)
 [void]$stack.Children.Add($msg)
 $buttons=[Windows.Controls.StackPanel]::new()
 $buttons.Orientation='Horizontal'
 $buttons.HorizontalAlignment='Right'
 $no=Button 'No'
 $no.MinWidth=78
 $no.IsCancel=$true
 $no.Margin=[Windows.Thickness]::new(0,0,8,0)
 $yes=Button 'Yes'
 $yes.Style=$window.Resources['PrimaryButton']
 $yes.MinWidth=78
 $yes.IsDefault=$true
 $yes.Add_Click({ $dialog.DialogResult=$true }.GetNewClosure())
 [void]$buttons.Children.Add($no)
 [void]$buttons.Children.Add($yes)
 [void]$stack.Children.Add($buttons)
 $dialog.Content=$outer
 return ($dialog.ShowDialog() -eq $true)
}
function Show-StudioMessage([string]$title,[string]$message,[string]$glyphHex='E946',[string]$glyphColor='',[Windows.Window]$ownerWindow=$null) {
 $dialog=[Windows.Window]::new()
 $dialog.Owner=if ($null -ne $ownerWindow) { $ownerWindow } else { $window }
 $dialog.Title=$title
 $dialog.Width=[Math]::Min(430,[Windows.SystemParameters]::WorkArea.Width)
 $dialog.SizeToContent='Height'
 $dialog.ResizeMode='NoResize'
 $dialog.WindowStyle='None'
 $dialog.AllowsTransparency=$true
 $dialog.Background=[Windows.Media.Brushes]::Transparent
 $dialog.WindowStartupLocation='CenterOwner'
 $dialog.ShowInTaskbar=$false
 $dialog.Resources.MergedDictionaries.Add($window.Resources)
 $dialog.FontFamily=$window.FontFamily
 $outer=[Windows.Controls.Border]::new()
 $outer.Margin=[Windows.Thickness]::new(14)
 $outer.CornerRadius=[Windows.CornerRadius]::new(14)
 $outer.Background=$window.Resources['Card']
 $outer.BorderBrush=$window.Resources['Line']
 $outer.BorderThickness=[Windows.Thickness]::new(1)
 $outer.Padding=[Windows.Thickness]::new(22,18,22,18)
 $shadow=New-Object Windows.Media.Effects.DropShadowEffect
 $shadow.Color=[Windows.Media.Colors]::Black
 $shadow.BlurRadius=22
 $shadow.ShadowDepth=4
 $shadow.Opacity=if ($state.Dark) { 0.5 } else { 0.2 }
 $outer.Effect=$shadow
 $outer.Add_MouseLeftButtonDown({param($s,$e) try { $dialog.DragMove() } catch {} }.GetNewClosure())
 $stack=[Windows.Controls.StackPanel]::new()
 $outer.Child=$stack
 $head=[Windows.Controls.DockPanel]::new()
 $badge=[Windows.Controls.Border]::new()
 $badge.Width=36;$badge.Height=36;$badge.CornerRadius=[Windows.CornerRadius]::new(10)
 $badge.Background=$window.Resources['Panel']
 $badge.BorderBrush=$window.Resources['Line']
 $badge.BorderThickness=[Windows.Thickness]::new(1)
 $badge.Margin=[Windows.Thickness]::new(0,0,12,0)
 $glyph=Text ([string][char][Convert]::ToInt32($glyphHex,16)) 18
 $glyph.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets')
 if ($glyphColor) { $glyph.Foreground=Brush $glyphColor } else { $glyph.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty,'Brand') }
 $glyph.HorizontalAlignment='Center';$glyph.VerticalAlignment='Center'
 $badge.Child=$glyph
 [void]$head.Children.Add($badge)
 $t=Text $title 16
 $t.FontWeight='SemiBold'
 $t.VerticalAlignment='Center'
 [void]$head.Children.Add($t)
 [void]$stack.Children.Add($head)
 $msg=Text $message 13 'Muted'
 $msg.Margin=[Windows.Thickness]::new(0,12,0,18)
 [void]$stack.Children.Add($msg)
 $ok=Button 'OK'
 $ok.Style=$window.Resources['PrimaryButton']
 $ok.MinWidth=78
 $ok.IsDefault=$true
 $ok.IsCancel=$true
 $ok.HorizontalAlignment='Right'
 $ok.Add_Click({ $dialog.Close() }.GetNewClosure())
 [void]$stack.Children.Add($ok)
 $dialog.Content=$outer
 [void]$dialog.ShowDialog()
}
function Log-LaunchException($record) {
 $ex=$record.Exception
 while($null -ne $ex){
  Log ('Exception: '+$ex.GetType().FullName+' | '+$ex.Message+' | HRESULT='+$ex.HResult)
  if($ex -is [ComponentModel.Win32Exception]){Log ('NativeErrorCode='+$ex.NativeErrorCode);if($ex.NativeErrorCode -eq 5){Log 'Windows returned access denied; underlying cause not established. No automatic retry or security bypass attempted.'}}
  $ex=$ex.InnerException
 }
}
function Start-UtilityProcess([string]$exe,[string]$arguments,[string]$name,[bool]$visible,[bool]$requiresAdmin){
 if(-not [IO.File]::Exists($exe)){throw "Executable not found: $exe"}
 $working=$env:SystemRoot
 if(-not [IO.Directory]::Exists($working)){throw "Working directory not found: $working"}
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=$exe
 $psi.Arguments=$arguments
 $psi.WorkingDirectory=$working
 # Interactive consoles use the normal Windows shell launch path. Hidden GUI launch retains CreateProcess.
 $psi.UseShellExecute=($visible -or ($requiresAdmin -and -not $admin))
 $psi.WindowStyle=if($visible){[Diagnostics.ProcessWindowStyle]::Normal}else{[Diagnostics.ProcessWindowStyle]::Hidden}
 $psi.CreateNoWindow=(-not $visible -and -not $psi.UseShellExecute)
 if($requiresAdmin -and -not $admin){$psi.Verb='runas'}
 Log ("Starting $name | Executable=$exe | WorkingDirectory=$working | ShellExecute=$($psi.UseShellExecute) | WindowStyle=$($psi.WindowStyle) | Elevated=$admin | Verb=$($psi.Verb) | ArgumentsLength=$($arguments.Length)")
 $p=[Diagnostics.Process]::Start($psi)
 if($null -eq $p){throw 'Windows did not return a process handle.'}
 [void]$state.Processes.Add($p)
 Log "Launched $name (PID $($p.Id))."
}
function Test-LocalLauncher([string]$kind){
 try {
  if($kind -eq 'PowerShell'){
   $exe=Resolve-PowerShell
   Start-UtilityProcess $exe '-NoLogo -NoProfile -NoExit -Command "Write-Host ''SUtility local PowerShell test: OK''"' 'Local PowerShell diagnostic' $true $false
  }else{
   $exe=Join-Path $env:SystemRoot 'System32\cmd.exe'
   Start-UtilityProcess $exe '/d /k echo SUtility local CMD test: OK' 'Local CMD diagnostic' $true $false
  }
 }catch{Log-LaunchException $_;Show-LaunchError $_.Exception.Message}
}
function Test-EncodedLauncher {
 try {
  $exe=Resolve-PowerShell
  $test="Write-Host 'SUtility local encoded diagnostic: OK'; Read-Host 'Press Enter to finish'"
  $test=$test.PadRight(230,' ')
  $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($test))
  Log 'Encoded diagnostic uses only local text output and input; no remote URL or system changes.'
  Start-UtilityProcess $exe "-NoExit -NoLogo -NoProfile -STA -EncodedCommand $encoded" 'Local encoded PowerShell diagnostic' $true $false
 }catch{Log-LaunchException $_;Show-LaunchError $_.Exception.Message}
}
function Test-EmbeddedLauncher {
 if($state.Session -and $state.Session.Running){Show-StudioMessage 'Session active' 'Close the current embedded session first.' 'E756';return}
 try {
  if(-not ('SUtility.Pty' -as [type])){Add-Type -TypeDefinition $native -Language CSharp}
  if($state.Session){$state.Session.Dispose();$state.Session=$null}
  $exe=Resolve-PowerShell
  $test='-NoLogo -NoProfile -NoExit -Command "Write-Host ''Embedded terminal diagnostic: OK''; Read-Host ''Type a test word and press Enter''"'
  $state.Screen=[SUtility.Screen]::new(100,29)
  $state.Session=Start-StudioPty $exe $test
  $ui.Console.Text='Connecting...';$ui.SessionTitle.Text='Local terminal diagnostic';$ui.TerminalStatus.Text='Local session only. Type a word, press Enter, then type exit.'
  Page 'Terminal';[void]$ui.Console.Focus();Log 'Started local embedded terminal diagnostic.'
 }catch{Log-LaunchException $_;Show-LaunchError $_.Exception.Message}
}
function Launch($tool,[bool]$forceExternal=$true,[string]$overrideUrl='',[string]$actionLabel=''){
 if($state.Session -and $state.Session.Running){Show-StudioMessage 'Session active' 'Stop the active terminal session before launching another tool.' 'E756';return}
 if(@($state.Processes | Where-Object {try{-not $_.HasExited}catch{$false}}).Count){if(-not (Confirm-StudioDialog 'Utility active' 'Another utility may still be running. Avoid overlapping system changes. Continue?' 'E7BA' '#F59E0B')){return}}
 $targetUrl=if($overrideUrl){$overrideUrl}else{$tool.Url}
 $displayTitle=if($actionLabel){"$($tool.Name) ($actionLabel)"}else{$tool.Name}
 if(-not (Confirm-StudioDialog $displayTitle "Do you want to launch $displayTitle?" $tool.Glyph $tool.Color)){return}
 try {$exe=Resolve-PowerShell} catch {Log $_.Exception.Message; Show-StudioMessage 'PowerShell unavailable' $_.Exception.Message 'E783' '#F87171';return}
 # No policy bypass, no security disabling, no automatic actions. User explicitly approves source launch.
 $argFormat='EncodedCommand'
 if($tool.Name -in 'Microsoft Activation Scripts','WinRAR'){
  [void][IO.Directory]::CreateDirectory($logDir)
  $targetFile=Join-Path $logDir 'launch_target.txt'
  [IO.File]::WriteAllText($targetFile,$targetUrl)
  $escapedTarget=$targetFile.Replace("'","''")
  $cmd="`$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; try { `$u=[IO.File]::ReadAllText('$escapedTarget').Trim(); Remove-Item -LiteralPath '$escapedTarget' -Force -ErrorAction SilentlyContinue; `$s=Invoke-RestMethod -Uri `$u; & ([scriptblock]::Create(([string]`$s).TrimStart([char]0xFEFF))) } catch { Write-Host (`$_.Exception.Message) -ForegroundColor Red; Read-Host 'Press Enter to close' }"
  $args="-NoLogo -NoProfile -STA -Command `"$cmd`""
  if($tool.Mode -eq 'Terminal' -and $forceExternal){$args="-NoExit $args"}
  $argFormat='Command'
 }else{
  $cmd="`$ErrorActionPreference='Stop'; try { `$s=Invoke-RestMethod -Uri '$targetUrl'; & ([scriptblock]::Create([string]`$s)) } catch { Write-Host (`$_.Exception.Message) -ForegroundColor Red; Read-Host 'Press Enter to close' }"
  if($tool.Mode -eq 'GUI'){$cmd="`$ErrorActionPreference='Stop'; try { `$s=Invoke-RestMethod -Uri '$targetUrl'; & ([scriptblock]::Create([string]`$s)) } catch { Add-Type -AssemblyName PresentationFramework; [void][Windows.MessageBox]::Show(`$_.Exception.Message,'Utility launch failed') }"}
  $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd));$args="-NoLogo -NoProfile -STA -EncodedCommand $encoded";if($tool.Mode -eq 'Terminal' -and $forceExternal){$args="-NoExit $args"}
 }
 Log ("Launch profile | Tool=$displayTitle | Mode=$($tool.Mode) | External=$forceExternal | ArgumentFormat=$argFormat | Source=$targetUrl")
 try {
  if($tool.Mode -eq 'Terminal' -and -not $forceExternal -and $admin -and -not $state.TerminalError){
   try { if (-not ('SUtility.Pty' -as [type])) { Add-Type -TypeDefinition $native -Language CSharp } } catch { Log ('Terminal initialization failed: '+$_.Exception.ToString());return }
   if($state.Session){$state.Session.Dispose();$state.Session=$null}
   try{$state.Session=Start-StudioPty $exe $args;$state.Screen=[SUtility.Screen]::new(100,29);$ui.Console.Text='Connecting...';$ui.SessionTitle.Text=$displayTitle;$ui.TerminalStatus.Text='Embedded session | A tool may still create its own external window.';Page 'Terminal';$ui.Console.Focus()|Out-Null;Remember-Launch $tool;Log "Started embedded session: $displayTitle";return}catch{Log-LaunchException $_;$cause=$_.Exception;while($cause.InnerException){$cause=$cause.InnerException};if(($cause -is [ComponentModel.Win32Exception] -and $cause.NativeErrorCode -eq 5) -or $cause.HResult -eq -2147024891){Show-LaunchError $cause.Message;return};if(-not (Confirm-StudioDialog 'Compatibility fallback' 'Embedded terminal could not start. Open an external window instead?' 'E756')){return}}
  } elseif($tool.Mode -eq 'Terminal' -and -not $forceExternal){if(-not (Confirm-StudioDialog 'Compatibility fallback' 'Embedded mode requires an elevated SUtility session and ConPTY support. Open the original external console instead?' 'E756')){return}}
  Start-UtilityProcess $exe $args $displayTitle ($tool.Mode -eq 'Terminal') $tool.Admin
  Remember-Launch $tool
 }catch{Log-LaunchException $_;Show-LaunchError $_.Exception.Message}
}
function Render {
 $ui.Cards.Children.Clear();$q=$ui.Search.Text.Trim();$list=@($tools|Where-Object{($state.Category -eq 'All tools' -or ($state.Category -eq 'Favorites' -and $state.Favorites.ContainsKey($_.Name)) -or ($state.Category -eq 'Recent' -and $state.Recent.ContainsKey($_.Name)) -or $_.Category -eq $state.Category) -and (-not $q -or ($_.Name+' '+$_.Author+' '+$_.Description+' '+$_.Category).IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0)});if ($state.Category -eq 'Recent') { $list=@($list | Sort-Object { $state.Recent[$_.Name] } -Descending) };$ui.Count.Text=if ($list.Count -eq 1) { '1 utility' } else { "$($list.Count) utilities" }
 if($list.Count -eq 0){$empty=Text $(if ($q) { 'No utilities match this search.' } elseif ($state.Category -eq 'Favorites') { 'Save a tool with the star in the tool library.' } else { 'Tools you open from the library will appear here.' }) 15 'Muted';$empty.Margin=[Windows.Thickness]::new(16);[void]$ui.Cards.Children.Add($empty);return}
 foreach($tool in $list){
  $card=New-Object Windows.Controls.Border;$card.CornerRadius=[Windows.CornerRadius]::new(12);$card.Margin=[Windows.Thickness]::new(0,0,14,14);$card.Padding=[Windows.Thickness]::new(12);$card.BorderThickness=[Windows.Thickness]::new(1);$card.SetResourceReference([Windows.Controls.Border]::BackgroundProperty,'Card');$card.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty,'Line');$card.MinHeight=140
  $stack=New-Object Windows.Controls.StackPanel;$card.Child=$stack;$top=New-Object Windows.Controls.DockPanel
  $favorite=Button $(if($state.Favorites.ContainsKey($tool.Name)){[string][char]0x2605}else{[string][char]0x2606});$favorite.Tag=$tool;$favorite.ToolTip='Toggle favorite';$favorite.FontSize=20;$favorite.Background=Brush '#00000000';$favorite.Padding=[Windows.Thickness]::new(7,1,7,1);[Windows.Controls.DockPanel]::SetDock($favorite,'Right');[void]$top.Children.Add($favorite);$favorite.Add_Click({param($s,$e)if($state.Favorites.ContainsKey($s.Tag.Name)){$state.Favorites.Remove($s.Tag.Name)}else{$state.Favorites[$s.Tag.Name]=$true};Set-Preference ('favorite-'+$s.Tag.Name) ($state.Favorites.ContainsKey($s.Tag.Name)).ToString();Render})
  $icon=Text ([char][Convert]::ToInt32($tool.Glyph,16)) 22;$icon.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets');$icon.Foreground=Brush $tool.Color;$tile=New-Object Windows.Controls.Border;$tile.Width=36;$tile.Height=36;$tile.CornerRadius=[Windows.CornerRadius]::new(15);$tile.HorizontalAlignment='Left';$tile.SetResourceReference([Windows.Controls.Border]::BackgroundProperty,'Panel');$icon.HorizontalAlignment='Center';$icon.VerticalAlignment='Center';$tile.Child=$icon;[void]$top.Children.Add($tile);[void]$stack.Children.Add($top)
  $name=Text $tool.Name 18;$name.FontWeight='SemiBold';$name.Margin=[Windows.Thickness]::new(0,9,0,3);[void]$stack.Children.Add($name);[void]$stack.Children.Add((Text ($tool.Author+'  /  '+$tool.Mode) 11 'Muted'));$desc=Text $tool.Description 12 'Muted';$desc.Margin=[Windows.Thickness]::new(0,6,0,10);$desc.MinHeight=34;[void]$stack.Children.Add($desc)
  $actions=New-Object Windows.Controls.DockPanel;$repo=Button 'Source';$repo.Tag=$tool.Repo;$repo.Margin=[Windows.Thickness]::new(8,0,0,0);[Windows.Controls.DockPanel]::SetDock($repo,'Right');[void]$actions.Children.Add($repo);$repo.Add_Click({param($s,$e)try {Start-Process $s.Tag} catch {Show-LaunchError $_.Exception.Message}})
  if($tool.PSObject.Properties['AltUrl'] -and $tool.AltUrl){
   $pair=New-Object Windows.Controls.Primitives.UniformGrid;$pair.Columns=2
   foreach($btnSpec in @(@('Download & License',$tool.Url,0,0,6,0),@('License Only',$tool.AltUrl,0,0,0,0))){
    $gb=Button $btnSpec[0];$gb.Style=$window.Resources['PrimaryButton'];$gb.FontSize=12;$gb.Padding=[Windows.Thickness]::new(6,7,6,7);$gb.Margin=[Windows.Thickness]::new($btnSpec[2],$btnSpec[3],$btnSpec[4],$btnSpec[5]);$gb.Tag=@{Tool=$tool;Url=$btnSpec[1];Label=$btnSpec[0]};$gb.Add_Click({param($s,$e)Launch $s.Tag.Tool $true $s.Tag.Url $s.Tag.Label})
    $cm=New-Object Windows.Controls.ContextMenu;$cm.Resources.MergedDictionaries.Add($window.Resources);$cm.Style=$window.Resources['StudioMenu'];$mi=New-Object Windows.Controls.MenuItem;$mi.Style=$window.Resources['StudioMenuItem'];$mi.Header='Open experimental embedded terminal';$mi.Tag=$gb.Tag;$mi.Add_Click({param($s,$e)Launch $s.Tag.Tool $false $s.Tag.Url $s.Tag.Label});[void]$cm.Items.Add($mi);$gb.ContextMenu=$cm;$gb.ToolTip='Opens an independent console. Embedded mode is experimental for supported tools.'
    [void]$pair.Children.Add($gb)
   }
   [void]$actions.Children.Add($pair)
  }else{
   $go=Button $(if($tool.Mode -eq 'GUI'){'Launch utility'}else{'Open console'});$go.Style=$window.Resources['PrimaryButton'];$go.Tag=$tool;[void]$actions.Children.Add($go);$go.Add_Click({param($s,$e)Launch $s.Tag});if($tool.Mode -eq 'Terminal'){$cm=New-Object Windows.Controls.ContextMenu;$cm.Resources.MergedDictionaries.Add($window.Resources);$cm.Style=$window.Resources['StudioMenu'];$mi=New-Object Windows.Controls.MenuItem;$mi.Style=$window.Resources['StudioMenuItem'];$mi.Header='Open experimental embedded terminal';$mi.Tag=$tool;$mi.Add_Click({param($s,$e)Launch $s.Tag $false});[void]$cm.Items.Add($mi);if($tool.Category -ne 'Licensing'){$go.ContextMenu=$cm};$go.ToolTip='Opens an independent console. Embedded mode is experimental for supported tools.'}
  }
  [void]$stack.Children.Add($actions);[void]$ui.Cards.Children.Add($card)
  $card.Add_MouseEnter({param($s,$e)$s.BorderBrush=Brush '#4EACA5';if($state.Animations){$shadow=New-Object Windows.Media.Effects.DropShadowEffect;$shadow.Color=[Windows.Media.ColorConverter]::ConvertFromString('#267E80');$shadow.BlurRadius=20;$shadow.ShadowDepth=0;$shadow.Opacity=0.28;$s.Effect=$shadow}});$card.Add_MouseLeave({param($s,$e)$s.Effect=$null;$s.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty,'Line')})
 }
}

function OverviewPanel($heading,$rows){
 $card=New-Object Windows.Controls.Border;$card.BorderThickness=[Windows.Thickness]::new(1);$card.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty,'Line');$card.CornerRadius=[Windows.CornerRadius]::new(12);$card.Padding=[Windows.Thickness]::new(14);$card.Margin=[Windows.Thickness]::new(0,0,8,8);$card.SetResourceReference([Windows.Controls.Border]::BackgroundProperty,'Card');$stack=New-Object Windows.Controls.StackPanel;$card.Child=$stack
 $title=Text $heading 15;$title.FontWeight='SemiBold';$title.Margin=[Windows.Thickness]::new(0,0,0,8);[void]$stack.Children.Add($title)
 foreach($key in $rows.Keys){$line=New-Object Windows.Controls.Grid;$c1=New-Object Windows.Controls.ColumnDefinition;$c1.Width=[Windows.GridLength]::new(1,[Windows.GridUnitType]::Star);$c2=New-Object Windows.Controls.ColumnDefinition;$c2.Width=[Windows.GridLength]::new(1.5,[Windows.GridUnitType]::Star);[void]$line.ColumnDefinitions.Add($c1);[void]$line.ColumnDefinitions.Add($c2);$label=Text $key 12 'Muted';$label.Margin=[Windows.Thickness]::new(0,0,14,0);$label.VerticalAlignment='Top';$value=Text ([string]$rows[$key]) 13;$value.FontWeight='Normal';$value.VerticalAlignment='Top';[Windows.Controls.Grid]::SetColumn($value,1);$line.Margin=[Windows.Thickness]::new(0,6,0,6);[void]$line.Children.Add($label);[void]$line.Children.Add($value);[void]$stack.Children.Add($line)}
 [void]$ui.OverviewDetails.Children.Add($card)
}
function ReadOverview {
 if($state.OverviewJob){return};$ui.RefreshOverview.IsEnabled=$false;$ui.OverviewStatus.Text='Refreshing device information...'
 $job=[PowerShell]::Create();[void]$job.AddScript(@'
 $ErrorActionPreference='Stop'
 $os=Get-CimInstance Win32_OperatingSystem;$pc=Get-CimInstance Win32_ComputerSystem;$cpu=Get-CimInstance Win32_Processor
 $bios=Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue
 $gpu=@(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue);$disks=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue)
 $net=@(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=True' -ErrorAction SilentlyContinue)
 [pscustomobject]@{OS=$os;PC=$pc;CPU=$cpu;BIOS=$bios;GPU=$gpu;Disks=$disks;Net=$net}
'@);$state.OverviewJob=$job;$state.OverviewAsync=$job.BeginInvoke()
}
function FinishOverview {
 if(-not $state.OverviewJob -or -not $state.OverviewAsync.IsCompleted){return}
 try{$d=@($state.OverviewJob.EndInvoke($state.OverviewAsync))[0];if(-not $d){throw 'No system data returned.'};$os=$d.OS;$pc=$d.PC;$cpu=$d.CPU;$ui.OverviewPC.Text=$pc.Name;$ui.OverviewOS.Text=$os.Caption;$ui.OverviewCPU.Text=($cpu.Name -join ', ');$used=$os.TotalVisibleMemorySize-$os.FreePhysicalMemory;$ui.OverviewRAM.Text=('{0:N1} / {1:N1} GB' -f ($used/1MB),($os.TotalVisibleMemorySize/1MB));if($os.TotalVisibleMemorySize){$ui.MemoryMeter.Value=100*$used/$os.TotalVisibleMemorySize};$ui.OverviewUptime.Text=('{0:dd}d {0:hh}h {0:mm}m' -f ((Get-Date)-$os.LastBootUpTime));$ui.OverviewDetails.Children.Clear()
 OverviewPanel 'Device & hardware' ([ordered]@{Manufacturer=$pc.Manufacturer;Model=$pc.Model;Cores=($cpu.NumberOfCores -join ', ');Threads=($cpu.NumberOfLogicalProcessors -join ', ');BIOS=$d.BIOS.SMBIOSBIOSVersion})
 OverviewPanel 'Operating system' ([ordered]@{Edition=$os.Caption;Build=$os.BuildNumber;Architecture=$os.OSArchitecture;Workgroup=$pc.Domain;User=$pc.UserName;Installed=$os.InstallDate;LastBoot=$os.LastBootUpTime})
 $rows=[ordered]@{};foreach($g in $d.GPU){$rows[$g.Name]=$g.DriverVersion};if(!$rows.Count){$rows['Graphics']='Unavailable'};OverviewPanel 'Graphics / drivers' $rows
 $rows=[ordered]@{};foreach($disk in $d.Disks){$rows[$disk.DeviceID]=('{0:N1} GB free of {1:N1} GB' -f ($disk.FreeSpace/1GB),($disk.Size/1GB))};if(!$rows.Count){$rows['Storage']='Unavailable'};OverviewPanel 'Storage / volumes' $rows
 $rows=[ordered]@{};foreach($n in $d.Net){$rows[[string]$n.Description]=(($n.IPAddress -join ', ')+' | Gateway '+($n.DefaultIPGateway -join ', '))};if(!$rows.Count){$rows['Network']='Unavailable'};OverviewPanel 'Network / addresses' $rows
 $state.OverviewLoaded=$true;$ui.OverviewStatus.Text='Last refreshed '+(Get-Date -Format 'HH:mm:ss');Fade $ui.OverviewDetails
 }catch{if (-not $state.OverviewLoaded) { $ui.OverviewOS.Text='Windows details unavailable';foreach ($n in 'OverviewCPU','OverviewRAM','OverviewUptime') { $ui[$n].Text='Unavailable' } };$ui.OverviewStatus.Text='Unable to read system details: '+$_.Exception.Message;Log $ui.OverviewStatus.Text}finally{$state.OverviewJob.Dispose();$state.OverviewJob=$null;$ui.RefreshOverview.IsEnabled=$true}
}

# Local account roles use well-known group SIDs on every Windows display language.
$roleGroups = [ordered]@{ Standard='S-1-5-32-545'; Administrator='S-1-5-32-544'; Guest='S-1-5-32-546' }

function Assert-ExactName([string]$value) {
    if ([string]::IsNullOrWhiteSpace($value) -or [Management.Automation.WildcardPattern]::ContainsWildcardCharacters($value)) {
        throw 'Enter one exact name without wildcard characters.'
    }
}

function Get-AccountTarget($values) {
    Assert-ExactName $values.Username
    $account = Get-LocalUser -Name $values.Username -ErrorAction Stop
    if ($values.ExpectedSid -and $account.SID.Value -ne $values.ExpectedSid) {
        throw 'The selected account changed. Refresh the list and select it again.'
    }
    return $account
}

function Get-ManagedMemberships($account) {
    foreach ($sid in $roleGroups.Values) {
        $members = @(Get-LocalGroupMember -SID $sid -ErrorAction Stop)
        if ($members.SID.Value -contains $account.SID.Value) { $sid }
    }
}

function Assert-AccountChangeAllowed($account, [string[]]$memberships, [switch]$RoleChange) {
    if ($account.SID.Value -match '-(500|501|503|504)$' -or $account.SID.Value -eq [Security.Principal.WindowsIdentity]::GetCurrent().User.Value) {
        throw 'Windows built-in accounts and your active account are protected from this action.'
    }
    if ($memberships -contains $roleGroups.Administrator) {
        $adminSids=@((Get-LocalGroupMember -SID $roleGroups.Administrator -ErrorAction Stop).SID.Value)
        $others=@(Get-LocalUser -ErrorAction Stop | Where-Object { $_.Enabled -and $_.SID.Value -ne $account.SID.Value -and $adminSids -contains $_.SID.Value })
        if (-not $others.Count) { throw 'At least one other enabled local administrator must remain before changing, disabling, or deleting this account.' }
    }
}

function Set-AccountRole($account, [string]$role, [string[]]$before) {
    if (-not $roleGroups.Contains($role)) { throw 'Choose a valid account role.' }
    $wanted = @($roleGroups[$role])
    if ($role -eq 'Administrator') { $wanted += $roleGroups.Standard }
    $added = @()
    $removed = @()
    try {
        foreach ($sid in $wanted) {
            if ($before -notcontains $sid) {
                Add-LocalGroupMember -SID $sid -Member $account -ErrorAction Stop
                $added += $sid
            }
        }
        foreach ($sid in $before) {
            if ($wanted -notcontains $sid) {
                Remove-LocalGroupMember -SID $sid -Member $account -Confirm:$false -ErrorAction Stop
                $removed += $sid
            }
        }
    } catch {
        $cause = $_.Exception.Message
        $issues = @()
        foreach ($sid in $removed) { try { Add-LocalGroupMember -SID $sid -Member $account -ErrorAction Stop } catch { $issues += $_.Exception.Message } }
        foreach ($sid in $added) { try { Remove-LocalGroupMember -SID $sid -Member $account -Confirm:$false -ErrorAction Stop } catch { $issues += $_.Exception.Message } }
        if ($issues.Count) { throw "Role update failed ($cause). Check memberships after a partial rollback: $($issues -join ' / ')" }
        throw $cause
    }
}

function New-StudioAccount($values) {
    $name = $values.Username
    if ($name.Length -gt 20 -or $name -match '["/\\\[\]:;|=,+*?<>@\x00-\x1f]' -or $name -match '^[. ]+$|[. ]$') {
        throw 'Use a valid Windows username of up to 20 characters.'
    }
    Assert-ExactName $name
    if (-not $roleGroups.Contains($values.Role)) { throw 'Choose an account role.' }
    # Create disabled so that an incomplete group assignment never enables logon.
    $account = New-LocalUser -Name $name -FullName $values.FullName -Description $values.Description -Password $values.Password -PasswordNeverExpires -Disabled -ErrorAction Stop
    try {
        $memberships = @(Get-ManagedMemberships $account)
        Set-AccountRole $account $values.Role $memberships
        Enable-LocalUser -SID $account.SID -ErrorAction Stop
    } catch {
        $reason = $_.Exception.Message
        try { Remove-LocalUser -SID $account.SID -ErrorAction Stop } catch { throw "Setup failed ($reason). Cleanup also failed. Inspect account '$name': $($_.Exception.Message)" }
        throw "Account setup was rolled back. $reason"
    }
}

function Get-AdapterTarget($values) {
    Assert-ExactName $values.Adapter
    $matches = @(Get-NetAdapter -Name $values.Adapter -ErrorAction Stop | Where-Object Name -eq $values.Adapter)
    if ($matches.Count -ne 1) { throw 'Choose one existing adapter.' }
    return $matches[0]
}

function Assert-UncPath([string]$path) {
    if ($path -notmatch '^\\\\[^\\/:*?"<>|]+\\[^\\/:*?"<>|]+(?:\\[^/:*?"<>|]*)?$') { throw 'Enter a network path such as \\server\share.' }
}

function Assert-DriveLetter([string]$letter) {
    if ($letter -notmatch '^[D-Z]:$') { throw 'Enter a drive letter from D: through Z:.' }
}

function Open-RepairProcess([string]$exe,[string]$arguments,[string]$label) {
    if ($state.Repair -and -not $state.Repair.HasExited) { throw 'A repair is already running. Wait for it to finish.' }
    $path = Join-Path $env:SystemRoot ('System32\' + $exe)
    $state.Repair = Start-Process -FilePath $path -ArgumentList $arguments -PassThru -ErrorAction Stop
    $state.RepairLabel = $label
    Log "$label started (PID $($state.Repair.Id))."
}

# Each page declares its inventory views and the forms that act on them.
# A query runs in an independent PowerShell instance and only receives its values.
$sections = [ordered]@{}
function Section($title, $description, $settingsLabel, $settingsUri) {
    $script:section = @{Title=$title; Description=$description; SettingsLabel=$settingsLabel; Settings=$settingsUri; Views=[ordered]@{}; Actions=[ordered]@{}}
    $sections[$title] = $script:section
}
function View($title, [scriptblock]$query) { $script:section.Views[$title] = $query }
function Task($title, $fields, $type, [scriptblock]$run, $note='') {
    $script:section.Actions[$title] = @{Title=$title; Fields=@($fields | Where-Object { $_ }); Type=$type; Run=$run; Note=$note}
}

Section 'User Management' 'Create local accounts, assign roles and manage sign-in access.' 'Account settings' 'ms-settings:otherusers'
View 'Local accounts' {
    $roles = @{}
    $unknown = @{}
    foreach ($pair in @(@('Administrator','S-1-5-32-544'),@('Guest','S-1-5-32-546'),@('Standard','S-1-5-32-545'))) {
        try {
            foreach ($member in @(Get-LocalGroupMember -SID $pair[1] -ErrorAction Stop)) {
                if (-not $roles.ContainsKey($member.SID.Value)) { $roles[$member.SID.Value]=$pair[0] }
            }
        } catch { $unknown[$pair[0]] = $true }
    }
    Get-LocalUser | Sort-Object Name | ForEach-Object {
        $role = if ($unknown.Count) { 'Unavailable' } elseif ($roles.ContainsKey($_.SID.Value)) { $roles[$_.SID.Value] } else { 'Custom' }
        [pscustomobject][ordered]@{Name=$_.Name; Role=$role; Status=if ($_.Enabled) {'Enabled'} else {'Disabled'}; 'Full name'=$_.FullName; Description=$_.Description; 'Last sign-in'=$_.LastLogon; SID=$_.SID.Value}
    }
}
View 'Local groups' { Get-LocalGroup | Sort-Object Name | Select-Object Name,Description,SID }
Task 'Create account' @('Username','Role','FullName','Description','Password','Repeat') 'Admin' { param($v) New-StudioAccount $v }
Task 'Edit account details' @('Username','FullName','Description') 'Admin' { param($v) $a=Get-AccountTarget $v; Set-LocalUser -SID $a.SID -FullName $v.FullName -Description $v.Description }
Task 'Change role' @('Username','Role') 'Admin' { param($v) $a=Get-AccountTarget $v; $before=@(Get-ManagedMemberships $a); Assert-AccountChangeAllowed $a $before -RoleChange; Set-AccountRole $a $v.Role $before } 'Changes membership in Users, Administrators and Guests. Other group memberships are preserved.'
Task 'Reset password' @('Username','Password','Repeat') 'Admin' { param($v) $a=Get-AccountTarget $v; Set-LocalUser -SID $a.SID -Password $v.Password } 'Resetting a password may affect access to encrypted files and stored credentials.'
Task 'Enable account' 'Username' 'Admin' { param($v) $a=Get-AccountTarget $v; Enable-LocalUser -SID $a.SID }
Task 'Disable account' 'Username' 'Admin' { param($v) $a=Get-AccountTarget $v; Assert-AccountChangeAllowed $a @(Get-ManagedMemberships $a); Disable-LocalUser -SID $a.SID }
Task 'Delete account' 'Username' 'Admin' { param($v) $a=Get-AccountTarget $v; Assert-AccountChangeAllowed $a @(Get-ManagedMemberships $a); Remove-LocalUser -SID $a.SID } 'Permanently removes the local account. Its profile files stay on disk.'
Task 'Group members' 'Group' 'Read' { param($v) Get-LocalGroupMember -Group $v.Group | Select-Object Name,ObjectClass,PrincipalSource,SID }

Section 'Network Centre' 'Inspect connections, test a host and configure adapter DNS.' 'Network settings' 'ms-settings:network-status'
View 'Adapters' { Get-NetAdapter | Sort-Object Name | Select-Object Name,Status,LinkSpeed,InterfaceDescription,MacAddress,InterfaceIndex }
View 'IP configuration' { Get-NetIPConfiguration | Select-Object InterfaceAlias,@{n='IPv4';e={$_.IPv4Address.IPAddress -join ', '}},@{n='IPv6';e={$_.IPv6Address.IPAddress -join ', '}},@{n='Gateway';e={$_.IPv4DefaultGateway.NextHop -join ', '}} }
View 'DNS servers' { Get-DnsClientServerAddress | Select-Object InterfaceAlias,AddressFamily,@{n='Servers';e={$_.ServerAddresses -join ', '}} }
View 'Known LAN devices' { Get-NetNeighbor | Select-Object InterfaceAlias,IPAddress,LinkLayerAddress,State }
View 'Routing table' { Get-NetRoute | Select-Object InterfaceAlias,DestinationPrefix,NextHop,RouteMetric }
View 'TCP connections' { Get-NetTCPConnection | Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State,OwningProcess }
View 'Firewall profiles' { Get-NetFirewallProfile | Select-Object Name,Enabled,DefaultInboundAction,DefaultOutboundAction }
Task 'Ping host' 'HostName' 'Read' { param($v) Test-Connection -ComputerName $v.HostName -Count 3 | Select-Object Address,ResponseTime,StatusCode }
Task 'DNS lookup' 'HostName' 'Read' { param($v) Resolve-DnsName -Name $v.HostName | Select-Object Name,Type,IPAddress,NameHost }
Task 'Set DNS servers' @('Adapter','Servers') 'Admin' { param($v)
    $nic=Get-AdapterTarget $v
    $addresses=@(foreach ($entry in $v.Servers.Split(',')) {
        $address=$null
        if (-not [ipaddress]::TryParse($entry.Trim(),[ref]$address) -or ($address.AddressFamily -eq 'InterNetwork' -and $entry.Trim() -notmatch '^\d+\.\d+\.\d+\.\d+$')) { throw "Invalid IP address: $entry" }
        $address.IPAddressToString
    })
    Set-DnsClientServerAddress -InterfaceIndex $nic.InterfaceIndex -ServerAddresses $addresses
}
Task 'Restore automatic DNS' 'Adapter' 'Admin' { param($v) $nic=Get-AdapterTarget $v; Set-DnsClientServerAddress -InterfaceIndex $nic.InterfaceIndex -ResetServerAddresses }
Task 'Flush DNS cache' @() 'Admin' { Clear-DnsClientCache }

Section 'LAN Sharing' 'Manage shared folders, review access and connect network drives.' 'Sharing settings' 'control.exe /name Microsoft.NetworkAndSharingCenter'
View 'Shared folders' { Get-SmbShare | Select-Object Name,Path,Description,Special,ScopeName }
View 'Mapped drives' { Get-SmbMapping | Select-Object LocalPath,RemotePath,Status }
View 'Active sessions' { Get-SmbSession | Select-Object ClientComputerName,ClientUserName,NumOpens,SessionId }
View 'Open files' { Get-SmbOpenFile | Select-Object Path,ClientComputerName,ClientUserName,FileId }
View 'SMB security' { Get-SmbServerConfiguration | Select-Object EnableSMB1Protocol,EnableSMB2Protocol,RequireSecuritySignature,EncryptData }
Task 'Create share' @('Share','Folder','Principal') 'Admin' { param($v)
    Assert-ExactName $v.Share
    $folder=Get-Item -LiteralPath $v.Folder -ErrorAction Stop
    if (-not $folder.PSIsContainer -or $folder.PSProvider.Name -ne 'FileSystem') { throw 'Select an existing folder on this device.' }
    $identity=[Security.Principal.NTAccount]::new($v.Principal).Translate([Security.Principal.SecurityIdentifier])
    if ($identity.Value -in 'S-1-1-0','S-1-5-7','S-1-5-32-546' -or $identity.Value -match '-501$') { throw 'Choose a named user or group for access.' }
    New-SmbShare -Name $v.Share -Path $folder.FullName -ReadAccess $v.Principal | Out-Null
} 'Grants read access at the share level. Windows also checks the NTFS permissions on the folder.'
Task 'Share permissions' 'Share' 'Read' { param($v) Get-SmbShareAccess -Name $v.Share | Select-Object AccountName,AccessControlType,AccessRight }
Task 'Folder permissions' 'Folder' 'Read' { param($v) (Get-Acl -LiteralPath $v.Folder).Access | Select-Object IdentityReference,FileSystemRights,AccessControlType,IsInherited }
Task 'Remove share' 'Share' 'Admin' { param($v)
    Assert-ExactName $v.Share
    $share=@(Get-SmbShare -Name $v.Share)
    if ($share.Count -ne 1 -or $share[0].Special) { throw 'Select one non-system share.' }
    $share[0] | Remove-SmbShare -Force
} 'Disconnects clients from this share. The folder and files stay on disk.'
Task 'Map network drive' @('Drive','UNC') 'Change' { param($v) Assert-DriveLetter $v.Drive; Assert-UncPath $v.UNC; New-SmbMapping -LocalPath $v.Drive -RemotePath $v.UNC -Persistent $true | Out-Null } 'Creates a persistent mapping for the current Windows sign-in context.'
Task 'Disconnect drive' 'Drive' 'Change' { param($v) Assert-DriveLetter $v.Drive; Remove-SmbMapping -LocalPath $v.Drive -UpdateProfile -Force }

Section 'Printer Management' 'Inspect print queues, manage printers and check the spooler.' 'Printer settings' 'ms-settings:printers'
View 'Printers' { Get-Printer | Sort-Object Name | Select-Object Name,PrinterStatus,DriverName,PortName,Shared }
View 'Drivers' { Get-PrinterDriver | Select-Object Name,Manufacturer,PrinterEnvironment }
View 'Ports' { Get-PrinterPort | Select-Object Name,PrinterHostAddress,PortNumber,Description }
View 'Spooler status' { Get-Service Spooler | Select-Object Name,DisplayName,Status,StartType }
Task 'Print jobs' 'Printer' 'Read' { param($v) Get-PrintJob -PrinterName $v.Printer | Select-Object ID,DocumentName,JobStatus,SubmittedTime,UserName }
Task 'Connect shared printer' 'PrinterUNC' 'Change' { param($v) Assert-UncPath $v.PrinterUNC; Add-Printer -ConnectionName $v.PrinterUNC }
Task 'Cancel print job' @('Printer','JobID') 'Admin' { param($v) Assert-ExactName $v.Printer; $id=0; if (-not [int]::TryParse($v.JobID,[ref]$id) -or $id -lt 1) { throw 'Enter a positive job ID.' }; Remove-PrintJob -PrinterName $v.Printer -ID $id }
Task 'Restart spooler' @() 'Admin' { Restart-Service -Name Spooler -ErrorAction Stop } 'Printing pauses while the service restarts.'

Section 'System Repair' 'Inspect service health and run Windows maintenance tools.' 'Recovery settings' 'ms-settings:recovery'
View 'Windows services' { Get-Service | Sort-Object DisplayName | Select-Object DisplayName,Status,StartType,Name }
View 'Storage health' { Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter,FileSystemLabel,HealthStatus,OperationalStatus,@{n='Free GB';e={[math]::Round($_.SizeRemaining/1GB,1)}} }
Task 'System file check' @() 'Repair' { Open-RepairProcess 'sfc.exe' '/scannow' 'System file check' } 'Scans protected system files and repairs damaged copies. Progress appears in a Windows console.'
Task 'Scan component store' @() 'Repair' { Open-RepairProcess 'dism.exe' '/Online /Cleanup-Image /ScanHealth' 'Component store scan' } 'Runs a Windows image health scan in a separate console.'
Task 'Restore component store' @() 'Repair' { Open-RepairProcess 'dism.exe' '/Online /Cleanup-Image /RestoreHealth' 'Component store repair' } 'Repairs the Windows component store. Windows may download repair files.'

$fieldInfo = @{
    Username=@('Username','text'); Role=@('Account role','role'); FullName=@('Full name (optional)','optional')
    Description=@('Description (optional)','optional'); Password=@('Password','password'); Repeat=@('Confirm password','password')
    HostName=@('Hostname or IP address','text'); Adapter=@('Adapter name','text'); Servers=@('DNS server addresses, separated by commas','text')
    Share=@('Share name','text'); Folder=@('Local folder path','text'); Principal=@('Windows user or group','text')
    Drive=@('Drive letter (e.g. Z:)','text'); UNC=@('Network path (e.g. \\server\share)','text')
    Group=@('Local group name','text'); Printer=@('Printer name','text'); JobID=@('Print job ID','text')
    PrinterUNC=@('Shared printer path (e.g. \\server\printer)','text')
}
function Read-SelectedValues($action) {
    $values = @{}
    $item = $ui.ResultGrid.SelectedItem
    if ($action.Title -in 'Create account','Create share','Map network drive','Connect shared printer' -or $item -isnot [System.Data.DataRowView]) { return $values }
    $map = switch ($state.ResultTitle) {
        'Local accounts' { @{Username='Name'; FullName='Full name'; Description='Description'; Role='Role'; ExpectedSid='SID'} }
        'Local groups' { @{Group='Name'} }
        'Adapters' { @{Adapter='Name'} }
        { $_ -in 'IP configuration','DNS servers','Routing table','Known LAN devices' } { @{Adapter='InterfaceAlias'} }
        'Shared folders' { @{Share='Name'; Folder='Path'} }
        'Mapped drives' { @{Drive='LocalPath'; UNC='RemotePath'} }
        'Printers' { @{Printer='Name'} }
        'Print jobs' { @{JobID='ID'} }
    }
    if ($map) { foreach ($key in $map.Keys) { $values[$key] = [string]$item[$map[$key]] } }
    if ($state.ResultTitle -eq 'Print jobs') { $values.Printer = $state.ResultValues.Printer }
    return $values
}
function Test-SameSecret([Security.SecureString]$first,[Security.SecureString]$second) {
    if ($first.Length -ne $second.Length) { return $false }
    $p=[IntPtr]::Zero
    $q=[IntPtr]::Zero
    try {
        $p=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($first)
        $q=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($second)
        for ($i=0; $i -lt $first.Length; $i++) {
            if ([Runtime.InteropServices.Marshal]::ReadInt16($p,2*$i) -ne [Runtime.InteropServices.Marshal]::ReadInt16($q,2*$i)) { return $false }
        }
        return $true
    } finally {
        if ($p -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p) }
        if ($q -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($q) }
    }
}
function Read-FormValues($form) {
    $values = @{}
    try {
        foreach ($key in $form.Action.Fields) {
            $control = $form.Controls[$key]
            switch ($fieldInfo[$key][1]) {
                'role' { $values[$key] = ($control.Children | Where-Object IsChecked).Content }
                'password' {
                    $values[$key] = $control.SecurePassword
                    if (-not $values[$key].Length) { throw "Enter the $($fieldInfo[$key][0].ToLower())." }
                }
                default {
                    $values[$key] = $control.Text.Trim()
                    if (-not $values[$key] -and $fieldInfo[$key][1] -ne 'optional') { throw "Enter a value for $($fieldInfo[$key][0])." }
                }
            }
        }
        if ($values.Repeat -and -not (Test-SameSecret $values.Password $values.Repeat)) { throw 'The two passwords do not match.' }
        if ($form.Initial.ExpectedSid -and $values.Username -eq $form.Initial.Username) { $values.ExpectedSid=$form.Initial.ExpectedSid }
        foreach ($key in 'Adapter','Share','Printer','Group','Username') { if ($values[$key]) { Assert-ExactName $values[$key] } }
        if ($values.HostName -and [Uri]::CheckHostName($values.HostName) -eq 'Unknown') { throw 'Enter one hostname or IP address.' }
        return $values
    } catch {
        foreach ($key in 'Password','Repeat') { if ($values[$key]) { $values[$key].Dispose() } }
        throw
    }
}
function Start-ElevatedStudio([string]$page,[string]$action,[string]$view) {
    if ($state.Session -and $state.Session.Running) { throw 'Close the embedded terminal before restarting the studio.' }
    $arguments = '-NoLogo -NoProfile -STA -File "' + $entryFile + '" -StartPage "' + $page + '"'
    if ($action) { $arguments += ' -StartAction "' + $action + '"' }
    if ($view -and $sections[$page].Views.Contains($view)) { $arguments += ' -StartView "'+$view+'"' }
    if ($action) {
        $record=Read-SelectedValues $sections[$page].Actions[$action]
        if ($record.Count) {
            $context=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($record | ConvertTo-Json -Compress)))
            $arguments+=' -Selection '+$context
        }
    }
    Start-Process -FilePath (Resolve-PowerShell) -Verb RunAs -ArgumentList $arguments -ErrorAction Stop
    $window.Close()
}
function Clear-FormSecrets($values) {
    foreach ($key in 'Password','Repeat') { if ($values -and $values[$key]) { $values[$key].Dispose() } }
}
function Start-StudioWrite($form,$values) {
    $worker=[PowerShell]::Create()
    try {
        $helpers=foreach ($name in 'Assert-ExactName','Get-AccountTarget','Get-ManagedMemberships','Assert-AccountChangeAllowed','Set-AccountRole','New-StudioAccount','Get-AdapterTarget','Assert-UncPath','Assert-DriveLetter') {
            'function '+$name+' {'+(Get-Command $name -CommandType Function).Definition+'}'
        }
        $source='param($roleGroups,$values)'+[Environment]::NewLine+'$ErrorActionPreference="Stop"'+[Environment]::NewLine+($helpers -join [Environment]::NewLine)+[Environment]::NewLine+'& {'+$form.Action.Run.ToString()+'} $values'
        [void]$worker.AddScript($source).AddArgument($roleGroups).AddArgument($values)
        $async=$worker.BeginInvoke()
        $state.WriteJob=@{ Worker=$worker; Async=$async; Form=$form; Values=$values }
    } catch { $worker.Dispose(); throw }
    $form.Submit.Content='Working'+[char]0x2026
    $form.Submit.IsEnabled=$false
    $form.Cancel.IsEnabled=$false
    $form.Fields.IsEnabled=$false
}
function Finish-StudioWrite {
    $job=$state.WriteJob
    if (-not $job -or -not $job.Async.IsCompleted) { return }
    $state.WriteJob=$null
    $form=$job.Form
    $values=$job.Values
    try {
        [void]$job.Worker.EndInvoke($job.Async)
        $target=@('Username','Share','Drive','Printer','Adapter','PrinterUNC' | ForEach-Object { if ($values[$_]) { $values[$_] } }) -join ' / '
        $message=$form.Action.Title+' completed'
        if ($target) { $message+=' '+[char]0x00B7+' '+$target }
        Log $message
        $form.Dialog.DialogResult=$true
        $view=switch ($form.Action.Title) {
            { $_ -in 'Map network drive','Disconnect drive' } { 'Mapped drives' }
            { $_ -in 'Set DNS servers','Restore automatic DNS' } { 'DNS servers' }
            default { @($sections[$state.Category].Views.Keys)[0] }
        }
        Select-StudioView $view
    } catch {
        $form.Error.Text=$_.Exception.GetBaseException().Message
        $form.Error.Visibility='Visible'
        Log ($form.Action.Title+' '+[char]0x00B7+' '+$form.Error.Text)
    } finally {
        Clear-FormSecrets $values
        $job.Worker.Dispose()
        $form.Submit.Content=$form.Action.Title
        $form.Cancel.IsEnabled=$true
        $form.Submit.IsEnabled=$true
        $form.Fields.IsEnabled=$true
    }
}
function Submit-StudioForm {
    $form=$state.Form
    $values=$null
    try {
        $values=Read-FormValues $form
        $action=$form.Action
        if ($action.Type -in 'Admin','Repair' -and -not $admin) { throw 'Run SUtility as administrator to use this action.' }
        if ($action.Title -eq 'Delete account' -and -not (Confirm-StudioDialog 'Delete account' "Do you want to permanently delete '$($values.Username)'?" 'E74D' '#F87171' $form.Dialog)) { return }
        $form.Error.Visibility='Collapsed'
        if ($action.Type -eq 'Read') { Show-Query $action.Title $action.Run $values }
        elseif ($action.Type -eq 'Repair') { & $action.Run $values }
        else {
            Start-StudioWrite $form $values
            $values=$null
            return
        }
        $form.Dialog.DialogResult=$true
    } catch {
        $form.Error.Text=$_.Exception.Message
        $form.Error.Visibility='Visible'
        Log ($form.Action.Title+' '+[char]0x00B7+' '+$_.Exception.Message)
    } finally { Clear-FormSecrets $values }
}
function Open-StudioForm($action) {
    if ($action.Type -in 'Admin','Repair' -and -not $admin) {
        if (Confirm-StudioDialog $action.Title 'Restart SUtility with administrator access to continue with this action?' 'E7EF') { Start-ElevatedStudio $state.Category $action.Title }
        return
    }
    $initial = Read-SelectedValues $action
    if ($state.StartSelection) {
        foreach ($prop in $state.StartSelection.PSObject.Properties) {
            if ($prop.Name -in $action.Fields -or $prop.Name -eq 'ExpectedSid') { $initial[$prop.Name]=[string]$prop.Value }
        }
        $state.StartSelection=$null
    }
    $dialog = [Windows.Window]::new()
    $dialog.Owner=$window
    $dialog.Title=$action.Title
    $dialog.Width=[Math]::Min(518,[Windows.SystemParameters]::WorkArea.Width)
    $dialog.MaxHeight=[Math]::Min(750,[Windows.SystemParameters]::WorkArea.Height)
    $dialog.SizeToContent='Height'
    $dialog.ResizeMode='NoResize'
    $dialog.WindowStyle='None'
    $dialog.AllowsTransparency=$true
    $dialog.Background=[Windows.Media.Brushes]::Transparent
    $dialog.WindowStartupLocation='CenterOwner'
    $dialog.ShowInTaskbar=$false
    $dialog.Resources.MergedDictionaries.Add($window.Resources)
    $dialog.FontFamily=$window.FontFamily
    $outer=[Windows.Controls.Border]::new()
    $outer.Margin=[Windows.Thickness]::new(14)
    $outer.CornerRadius=[Windows.CornerRadius]::new(14)
    $outer.Background=$window.Resources['Card']
    $outer.BorderBrush=$window.Resources['Line']
    $outer.BorderThickness=[Windows.Thickness]::new(1)
    $outer.Padding=[Windows.Thickness]::new(24,18,24,18)
    $shadow=New-Object Windows.Media.Effects.DropShadowEffect
    $shadow.Color=[Windows.Media.Colors]::Black;$shadow.BlurRadius=22;$shadow.ShadowDepth=4;$shadow.Opacity=if ($state.Dark) { 0.5 } else { 0.2 }
    $outer.Effect=$shadow
    $content=[Windows.Controls.DockPanel]::new()
    $outer.Child=$content
    $dialog.Content=$outer
    $top=[Windows.Controls.StackPanel]::new()
    $top.Background=[Windows.Media.Brushes]::Transparent
    $top.Add_MouseLeftButtonDown({param($s,$e) try { $dialog.DragMove() } catch {} }.GetNewClosure())
    [Windows.Controls.DockPanel]::SetDock($top,'Top')
    [void]$content.Children.Add($top)
    $topRow=[Windows.Controls.DockPanel]::new()
    $closeForm=Button ([string][char]0xE8BB)
    $closeForm.Style=$window.Resources['IconButton']
    $closeForm.Focusable=$false
    $closeForm.Add_Click({ if (-not $state.WriteJob) { $dialog.Close() } }.GetNewClosure())
    [Windows.Controls.DockPanel]::SetDock($closeForm,'Right')
    [void]$topRow.Children.Add($closeForm)
    $eyebrow=Text $state.Category 11 'Brand'
    $eyebrow.FontWeight='SemiBold'
    $eyebrow.VerticalAlignment='Center'
    [void]$topRow.Children.Add($eyebrow)
    [void]$top.Children.Add($topRow)
    $heading=Text $action.Title 23
    $heading.FontWeight='SemiBold'
    $heading.Margin=[Windows.Thickness]::new(0,2,0,7)
    [void]$top.Children.Add($heading)
    if ($action.Note) { [void]$top.Children.Add((Text $action.Note 12 'Muted')) }
    $bottom=[Windows.Controls.StackPanel]::new()
    [Windows.Controls.DockPanel]::SetDock($bottom,'Bottom')
    [void]$content.Children.Add($bottom)
    $issue=Text '' 12
    $issue.Foreground=Brush $(if ($state.Dark) {'#FFACAC'} else {'#A52236'})
    $issue.Visibility='Collapsed'
    $issue.Margin=[Windows.Thickness]::new(0,9,0,0)
    [void]$bottom.Children.Add($issue)
    $buttons=[Windows.Controls.WrapPanel]::new()
    $buttons.HorizontalAlignment='Right'
    $buttons.Margin=[Windows.Thickness]::new(0,16,0,0)
    [void]$bottom.Children.Add($buttons)
    $cancel=Button 'Cancel'
    $cancel.IsCancel=$true
    $cancel.Margin=[Windows.Thickness]::new(0,0,8,0)
    [void]$buttons.Children.Add($cancel)
    $submit=Button $action.Title
    $submit.Style=$window.Resources['PrimaryButton']
    $submit.IsDefault=$true
    [void]$buttons.Children.Add($submit)
    $scroller=[Windows.Controls.ScrollViewer]::new()
    $scroller.VerticalScrollBarVisibility='Auto'
    $fields=[Windows.Controls.StackPanel]::new()
    $scroller.Content=$fields
    [void]$content.Children.Add($scroller)
    $controls=@{}
    foreach ($key in $action.Fields) {
        $label=Text $fieldInfo[$key][0] 12
        $label.FontWeight='SemiBold'
        $label.Margin=[Windows.Thickness]::new(0,10,0,4)
        [void]$fields.Children.Add($label)
        switch ($fieldInfo[$key][1]) {
            'role' {
                $control=[Windows.Controls.WrapPanel]::new()
                foreach ($role in $roleGroups.Keys) {
                    $choice=[Windows.Controls.RadioButton]::new()
                    $choice.Content=$role
                    $choice.GroupName='AccountRole'
                    $choice.Margin=[Windows.Thickness]::new(0,5,14,5)
                    $choice.Foreground=$window.Resources['Text']
                    $choice.IsChecked=if ($roleGroups.Contains([string]$initial.Role)) { $role -eq $initial.Role } else { $role -eq 'Standard' }
                    $choice.ToolTip=switch ($role) { 'Standard' {'Local Users group'} 'Administrator' {'Local Administrators and Users groups'} 'Guest' {'Named local account in Guests. Sign-in follows local guest policy.'} }
                    [void]$control.Children.Add($choice)
                }
            }
            'password' { $control=[Windows.Controls.PasswordBox]::new(); $control.MinHeight=34 }
            default {
                $control=[Windows.Controls.TextBox]::new()
                $control.Text=[string]$initial[$key]
                $control.MinHeight=34
                if ($key -eq 'Username' -and $initial.ExpectedSid) { $control.IsReadOnly=$true }
            }
        }
        [Windows.Automation.AutomationProperties]::SetName($control,$fieldInfo[$key][0])
        $controls[$key]=$control
        [void]$fields.Children.Add($control)
        if ($key -eq 'Role') {
            $roleNote=Text ([string]($control.Children | Where-Object IsChecked).ToolTip) 12 'Muted'
            foreach ($choice in $control.Children) {
                $choice.Tag=$roleNote
                $choice.Add_Checked({param($sender,$e) $sender.Tag.Text=[string]$sender.ToolTip})
            }
            [void]$fields.Children.Add($roleNote)
        }
    }
    $state.Form=@{Action=$action; Initial=$initial; Controls=$controls; Dialog=$dialog; Error=$issue; Submit=$submit; Cancel=$cancel; Fields=$fields}
    $dialog.Add_Closing({param($sender,$e) if ($state.WriteJob) { $e.Cancel=$true }})
    $submit.Add_Click({ Submit-StudioForm })
    if ($action.Fields.Count) { [void]$controls[$action.Fields[0]].Focus() }
    try { [void]$dialog.ShowDialog() } finally {
        foreach ($key in 'Password','Repeat') { if ($controls[$key]) { $controls[$key].Clear() } }
        $state.Form=$null
    }
}
function Update-SummaryCards($rows) {
    $primary=@($sections[$state.Category].Views.Keys)[0]
    $ui.SummaryCards.Children.Clear()
    $ui.SummaryCards.Visibility=if ($state.ResultTitle -eq $primary) { 'Visible' } else { 'Collapsed' }
    if ($ui.SummaryCards.Visibility -ne 'Visible') { return }
    $details=switch ($state.Category) {
        'User Management' { @(@('Local accounts',''),@('Enabled','Status','Enabled'),@('Administrators','Role','Administrator')) }
        'Network Centre' { @(@('Adapters',''),@('Connected','Status','Up'),@('Disconnected','Status','Disconnected')) }
        'LAN Sharing' { @(@('Shared folders',''),@('User shares','Special','False'),@('System shares','Special','True')) }
        'Printer Management' { @(@('Printers',''),@('Shared','Shared','True'),@('Queues ready','PrinterStatus','Normal')) }
        'System Repair' { @(@('Services',''),@('Running','Status','Running'),@('Stopped','Status','Stopped')) }
    }
    foreach ($metric in $details) {
        $value=if ($null -eq $rows) { [string][char]0x2014 } elseif ($metric[1]) {
            @($rows | Where-Object { [string]$_.($metric[1]) -eq $metric[2] }).Count
        } else { $rows.Count }
        if ($metric[0] -eq 'Administrators' -and @($rows | Where-Object Role -eq 'Unavailable').Count) { $value=[string][char]0x2014 }
        $tile=[Windows.Controls.Border]::new()
        $tile.Style=$window.Resources['GlassCard']
        $tile.Padding=[Windows.Thickness]::new(14,8,14,9)
        $tile.Margin=[Windows.Thickness]::new(0,0,8,0)
        $stack=[Windows.Controls.StackPanel]::new()
        [void]$stack.Children.Add((Text $metric[0] 12 'Muted'))
        $number=Text ([string]$value) 21
        $number.FontWeight='SemiBold'
        [void]$stack.Children.Add($number)
        $tile.Child=$stack
        [void]$ui.SummaryCards.Children.Add($tile)
    }
}
function Set-ResultMessage([string]$message) {
    $ui.ReadElevate.Visibility="Collapsed"
    $ui.AdminOutput.Text=$message
    $ui.AdminOutput.Visibility='Visible'
    $ui.ResultGrid.Visibility='Collapsed'
    $ui.ResultCount.Text=''
}
function Show-Query([string]$title, [scriptblock]$query, $values) {
    $state.ReadToken++
    $state.ResultTitle=$title
    $state.ResultValues=$values
    Update-SummaryCards $null
    $state.Table=$null
    $ui.ResultGrid.ItemsSource=$null
    $ui.ResultHeading.Text=$title
    $ui.RecordFilter.Clear()
    if ($sections[$state.Category] -and -not $sections[$state.Category].Views.Contains($title)) {
        $state.ChangingView=$true
        if (-not $ui.ViewChoice.Items.Contains($title)) { [void]$ui.ViewChoice.Items.Add($title) }
        $ui.ViewChoice.SelectedItem=$title
        $state.ChangingView=$false
    }
    Set-ResultMessage ('Loading ' + $title.ToLower() + [char]0x2026)
    $request=@{Title=$title; Query=$query.ToString(); Values=$values; Epoch=$state.PageEpoch; Token=$state.ReadToken}
    if ($state.ReadJob) { $state.PendingRead=$request } else { Start-QueryWorker $request }
}
function Start-QueryWorker($request) {
    $worker=[PowerShell]::Create()
    try {
        [void]$worker.AddScript('$ErrorActionPreference="Stop"; & { '+$request.Query+' } @args').AddArgument($request.Values)
        $state.ReadAsync=$worker.BeginInvoke()
        $state.ReadJob=$worker
        $state.ReadRequest=$request
    } catch { $worker.Dispose(); Set-ResultMessage $_.Exception.Message }
}
function Update-RecordFilter {
    $q=$ui.RecordFilter.Text.Trim()
    $ui.FilterHint.Visibility=if ($q) { 'Collapsed' } else { 'Visible' }
    $table=$state.Table
    if ($null -eq $table) { return }
    # Escape DataView LIKE metacharacters one at a time, including a literal closing bracket.
    $literal= -join $(foreach ($c in $q.ToCharArray()) { switch ($c) { "'" { "''" } '[' { '[[]' } ']' { '[]]' } '%' { '[%]' } '*' { '[*]' } default { $c } } })
    $table.DefaultView.RowFilter=if ($q) { ($table.Columns | ForEach-Object { '['+$_.ColumnName+"] LIKE '%"+$literal+"%'" }) -join ' OR ' } else { '' }
    $count=$table.DefaultView.Count
    $ui.ResultCount.Text=if ($q) { "$count of $($table.Rows.Count)" } elseif ($count -eq 1) { '1 record' } else { "$count records" }
    $ui.AdminOutput.Visibility=if ($count) { 'Collapsed' } else { 'Visible' }
    $ui.AdminOutput.Text='No matching records.'
    $ui.ResultGrid.Visibility=if ($count) { 'Visible' } else { 'Collapsed' }
}
function Finish-SUtilityRead {
    if (-not $state.ReadJob -or -not $state.ReadAsync.IsCompleted) { return }
    $request=$state.ReadRequest
    $current=($request.Epoch -eq $state.PageEpoch -and $request.Token -eq $state.ReadToken)
    try {
        $data=@($state.ReadJob.EndInvoke($state.ReadAsync))
        if ($current) {
            Update-SummaryCards $data
            if ($data.Count) {
                $table=[Data.DataTable]::new()
                foreach ($property in $data[0].PSObject.Properties) { [void]$table.Columns.Add($property.Name,[string]) }
                foreach ($item in $data) {
                    $row=$table.NewRow()
                    foreach ($col in $table.Columns) { $row[$col.ColumnName]=[string]($item.($col.ColumnName) -join ', ') }
                    [void]$table.Rows.Add($row)
                }
                $state.Table=$table
                $ui.ResultGrid.ItemsSource=$table.DefaultView
                Update-RecordFilter
            } else { Set-ResultMessage ('No records in '+$request.Title.ToLower()+'.'); $ui.ResultCount.Text='0 records' }
        }
    } catch {
        if ($current) {
            $detail=$_.Exception.GetBaseException().Message
            if (-not $admin -and $detail -match 'access.+denied|0x80070005') {
                Set-ResultMessage ('Windows requires administrator access to read '+$request.Title.ToLower()+'.')
                $ui.ReadElevate.Visibility='Visible'
            } else { Set-ResultMessage ('Could not read '+$request.Title.ToLower()+'. '+$detail) }
            Log ($request.Title+' '+[char]0x00B7+' '+$detail)
        }
    } finally { $state.ReadJob.Dispose(); $state.ReadJob=$null }
    $pending=$state.PendingRead
    $state.PendingRead=$null
    if ($pending -and $pending.Epoch -eq $state.PageEpoch -and $pending.Token -eq $state.ReadToken) { Start-QueryWorker $pending }
}
function Select-StudioView([string]$title) {
    $state.ChangingView=$true
    foreach ($label in @($ui.ViewChoice.Items)) {
        if (-not $sections[$state.Category].Views.Contains($label)) { $ui.ViewChoice.Items.Remove($label) }
    }
    $ui.ViewChoice.SelectedItem=$title
    $state.ChangingView=$false
    Show-Query $title $sections[$state.Category].Views[$title] @{}
}
function Show-StudioSection($section) {
    $state.ChangingView=$true
    $ui.ViewChoice.Items.Clear()
    foreach ($viewName in $section.Views.Keys) { [void]$ui.ViewChoice.Items.Add($viewName) }
    $first=@($section.Actions.Values)[0]
    $ui.PrimaryAction.Content=$first.Title
    $ui.PrimaryAction.Tag=$first
    $menu=[Windows.Controls.ContextMenu]::new()
    $menu.Resources.MergedDictionaries.Add($window.Resources)
    $menu.Style=$window.Resources['StudioMenu']
    $second=@($section.Actions.Values)[1]
    $ui.SecondaryAction.Content=$second.Title
    $ui.SecondaryAction.Tag=$second
    $ui.SecondaryAction.IsEnabled=$section.Title -ne 'User Management'
    $ui.SecondaryAction.ToolTip=if ($section.Title -eq 'User Management') { 'Select a local account to edit its details.' } else { $second.Title }
    [Windows.Controls.ToolTipService]::SetShowOnDisabled($ui.SecondaryAction,$true)
    foreach ($action in @($section.Actions.Values | Select-Object -Skip 2)) {
        $entry=[Windows.Controls.MenuItem]::new()
        $entry.Style=$window.Resources['StudioMenuItem']
        $entry.Header=$action.Title
        $entry.Tag=$action
        $entry.Add_Click({ param($sender,$e) try { Open-StudioForm $sender.Tag } catch { Show-LaunchError $_.Exception.Message } })
        [void]$menu.Items.Add($entry)
    }
    $ui.MoreActions.ContextMenu=$menu
    $ui.SettingsAction.Content=$section.SettingsLabel
    $ui.SettingsAction.Tag=$section.Settings
    Select-StudioView @($section.Views.Keys)[0]
}
$ui.ReadElevate.Add_Click({ try { Start-ElevatedStudio $state.Category '' $state.ResultTitle } catch { Show-LaunchError $_.Exception.Message } })
$ui.SecondaryAction.Add_Click({ param($sender,$e) try { Open-StudioForm $sender.Tag } catch { Show-LaunchError $_.Exception.Message } })
$ui.PrimaryAction.Add_Click({ param($sender,$e) try { Open-StudioForm $sender.Tag } catch { Show-LaunchError $_.Exception.Message } })
$ui.MoreActions.Add_Click({ param($sender,$e) $sender.ContextMenu.PlacementTarget=$sender; $sender.ContextMenu.Placement='Bottom'; $sender.ContextMenu.IsOpen=$true })
$ui.SettingsAction.Add_Click({ param($sender,$e) try {
    if ($sender.Tag -like 'control.exe *') { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\control.exe') -ArgumentList '/name Microsoft.NetworkAndSharingCenter' }
    else { Start-Process $sender.Tag }
} catch { Show-LaunchError $_.Exception.Message } })
$ui.ViewChoice.Add_SelectionChanged({ if (-not $state.ChangingView -and $sections[$state.Category].Views.Contains([string]$ui.ViewChoice.SelectedItem)) { Select-StudioView ([string]$ui.ViewChoice.SelectedItem) } })
$ui.RefreshList.Add_Click({
    $section=$sections[$state.Category]
    if ($section.Views.Contains($state.ResultTitle)) { Select-StudioView $state.ResultTitle }
    else { Show-Query $state.ResultTitle $section.Actions[$state.ResultTitle].Run $state.ResultValues }
})
$ui.RecordFilter.Add_TextChanged({ Update-RecordFilter })
$ui.ResultGrid.Add_SelectionChanged({
    if ($state.Category -eq 'User Management') {
        $ui.SecondaryAction.IsEnabled=($state.ResultTitle -eq 'Local accounts' -and $ui.ResultGrid.SelectedItem -is [Data.DataRowView])
    }
})
$ui.ResultGrid.Add_AutoGeneratingColumn({
    param($sender,$e)
    if ($e.Column -is [Windows.Controls.DataGridTextColumn]) {
        if ($e.PropertyName -eq 'Status') { $e.Column.ElementStyle=$window.Resources['CellStatus'] }
        if ($e.PropertyName -eq 'Role') { $e.Column.ElementStyle=$window.Resources['CellRole'] }
        $e.Column.Header=($e.PropertyName -creplace '([a-z])([A-Z])','$1 $2')
    }
})
$ui.Stop.Add_Click({if($state.Session){if($state.Session.Running -and -not (Confirm-StudioDialog 'Stop terminal' 'Stopping may interrupt system changes. Stop this session?' 'E7BA' '#F59E0B')){return};$state.Session.Dispose();$state.Session=$null;$ui.SessionTitle.Text='No active session';Log 'Terminal session closed.';$ui.TerminalStatus.Text='Session closed. Detached child processes may still be running.'}})
$ui.TestPS.Add_Click({Test-LocalLauncher 'PowerShell'});$ui.TestCMD.Add_Click({Test-LocalLauncher 'CMD'});$ui.TestEncoded.Add_Click({Test-EncodedLauncher});$ui.TestEmbedded.Add_Click({Test-EmbeddedLauncher});$ui.OpenLog.Add_Click({try{Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList ('"'+$logDir+'"') -ErrorAction Stop}catch{Log-LaunchException $_;Show-LaunchError $_.Exception.Message}})
$ui.Copy.Add_Click({try{[Windows.Clipboard]::SetText($ui.Console.Text)}catch{Log $_.Exception.Message}});$ui.External.Add_Click({try {Start-Process -FilePath (Resolve-PowerShell) -ErrorAction Stop} catch {Log $_.Exception.ToString();Show-StudioMessage 'Terminal launch failed' $_.Exception.Message 'E783' '#F87171'}})
$ui.Console.Add_PreviewTextInput({param($s,$e)if($state.Session -and $state.Session.Running){try{$state.Session.Send($e.Text);$e.Handled=$true}catch{Log $_.Exception.Message}}})
$ui.Console.Add_PreviewKeyDown({param($s,$e)if(-not $state.Session -or -not $state.Session.Running){return};$key=$e.Key.ToString();$mods=[Windows.Input.Keyboard]::Modifiers;$ctrl=($mods -band [Windows.Input.ModifierKeys]::Control);$shift=($mods -band [Windows.Input.ModifierKeys]::Shift);$v=$null;if($ctrl -and $shift -and $key -eq 'C'){[Windows.Clipboard]::SetText($ui.Console.Text);$e.Handled=$true;return};if($ctrl -and $shift -and $key -eq 'V'){$v=[Windows.Clipboard]::GetText()}elseif($ctrl -and $key -eq 'C'){$v=[string][char]3}else{$esc=[string][char]27;$v=switch($key){'Return'{"`r"};'Back'{[string][char]127};'Tab'{"`t"};'Escape'{$esc};'Up'{$esc+'[A'};'Down'{$esc+'[B'};'Right'{$esc+'[C'};'Left'{$esc+'[D'};'Home'{$esc+'[H'};'End'{$esc+'[F'};'Delete'{$esc+'[3~'};default{$null}}};if($null -ne $v){try{$state.Session.Send([string]$v);$e.Handled=$true}catch{Log $_.Exception.Message}}})
$timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(150);$timer.Add_Tick({try{FinishOverview;Finish-SUtilityRead;Finish-StudioWrite;
 $active=($state.Session -and $state.Session.Running);$ui.Stop.IsEnabled=$active;$ui.BeginShell.IsEnabled=-not $active;$ui.Copy.IsEnabled=-not [string]::IsNullOrEmpty($ui.Console.Text);
 if ($state.Repair -and $state.Repair.HasExited) { Log ($state.RepairLabel+' exited with code '+$state.Repair.ExitCode+'.'); $state.Repair.Dispose(); $state.Repair=$null };if($state.Session){$chunk=$state.Session.Drain();if($chunk){$state.Screen.Feed($chunk);$ui.Console.Text=$state.Screen.Text()};if(-not $state.Session.Running){$state.Session.Dispose();$state.Session=$null;$ui.TerminalStatus.Text='Parent process exited. An external child window may still be open.';$ui.SessionTitle.Text='Session ended';Log 'Embedded parent process exited.'}};for($i=$state.Processes.Count-1;$i -ge 0;$i--){try{if($state.Processes[$i].HasExited){Log ('Original process exited (PID '+$state.Processes[$i].Id+').');$state.Processes[$i].Dispose();$state.Processes.RemoveAt($i)}}catch{}}}catch{Log ('Monitor error: '+$_.Exception.ToString())}});$timer.Start()

# The navigation model supplies both the sidebar and the breadcrumb.
$navPages=[ordered]@{
    'Dashboard'=@('Workspace','E80F','Overview','Hardware, Windows and resource usage on this device.')
    'User Management'=@('Administration','E77B','User Management','')
    'Network Centre'=@('Administration','E968','Network Centre','')
    'LAN Sharing'=@('Administration','E8B7','LAN Sharing','')
    'Printer Management'=@('Administration','E749','Printer Management','')
    'System Repair'=@('Administration','E90F','System Repair','')
    'All tools'=@('Library','E8F1','Tool library','Find and launch utilities from their publishers.')
    'Favorites'=@('Library','E734','Favorites','Utilities you have saved for quick access.')
    'Recent'=@('Library','E81C','Recently opened','Your latest utility launches, newest first.')
    'Terminal'=@('Session','E756','Terminal','Open a local PowerShell session or work in a separate window.')
    'Activity'=@('Session','E9D9','Activity','Review recent operations and run launcher diagnostics.')
}
function SetTheme {
    $palette=if ($state.Dark) {
        @{Bg='#171925';Panel='#1C1F2D';Card='#232635';Line='#383B51';Text='#F3F2FA';Muted='#B4B4CC';Hover='#35374F';Brand='#C2B6FF';Accent='#6950C7'}
    } else {
        @{Bg='#F4F5FA';Panel='#F9FAFD';Card='#FFFFFF';Line='#DEDFE9';Text='#202338';Muted='#5D6177';Hover='#ECE9FA';Brand='#5744AB';Accent='#6149C5'}
    }
    foreach ($key in $palette.Keys) { $window.Resources[$key]=Brush $palette[$key] }
    $window.Resources['Positive']=Brush $(if ($state.Dark) { '#87DAB6' } else { '#18724F' })
    $ui.Theme.Content=if ($state.Dark) { [char]0xE706 } else { [char]0xE708 }
    $ui.Theme.ToolTip=if ($state.Dark) { 'Use light theme' } else { 'Use dark theme' }
}
function Set-Preference([string]$key,[string]$value) {
    try {
        [void][IO.Directory]::CreateDirectory($prefDir)
        $target=Join-Path $prefDir ($key+'.txt')
        $temp=Join-Path $prefDir ([guid]::NewGuid().ToString()+'.tmp')
        [IO.File]::WriteAllText($temp,$value)
        try { [IO.File]::Move($temp,$target) } catch [IO.IOException] {
            if ([IO.File]::Exists($target)) { [IO.File]::Replace($temp,$target,[Management.Automation.Language.NullString]::Value) } else { throw }
        }
    } catch { Log ('Could not save preference '+[char]0x00B7+' '+$_.Exception.Message) } finally {
        if ($temp -and [IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}
function Get-Preference([string]$key) {
    $file=Join-Path $prefDir ($key+'.txt')
    if ([IO.File]::Exists($file)) { try { [IO.File]::ReadAllText($file) } catch { Log ('Could not read preference '+[char]0x00B7+' '+$key) } }
}
function Remember-Launch($tool) {
    $date=[datetime]::UtcNow.ToString('o')
    $state.Recent[$tool.Name]=$date
    Set-Preference ('recent-'+$tool.Name) $date
}
function Update-Columns {
    $width=$window.ActualWidth-$ui.SidebarColumn.Width.Value-62
    $ui.Cards.Columns=if ($width -gt 1030) {3} elseif ($width -gt 595) {2} else {1}
    $ui.OverviewDetails.Columns=if ($width -gt 620) {2} else {1}
    $ui.Metrics.Columns=if ($width -gt 505) {3} else {1}
}
function Page([string]$name) {
    if (-not $navPages.Contains($name)) { $name='Dashboard' }
    $state.Category=$name
    $state.PageEpoch++
    $state.PendingRead=$null
    $ui.Status.Text=if ($state.Repair -and -not $state.Repair.HasExited) { $state.RepairLabel+' is running.' } else { 'Ready  '+[char]0x00B7+'  '+$env:COMPUTERNAME }
    foreach ($button in $ui.Nav.Children) {
        if ($button -is [Windows.Controls.Button]) {
            $selected=$button.Tag -eq $name
            $button.Background=if ($selected) { Brush '#53458C' } else { [Windows.Media.Brushes]::Transparent }
            $button.FontWeight=if ($selected) {'SemiBold'} else {'Normal'}
            $button.Content.Children[0].Foreground=if ($selected) { Brush '#E1D8FF' } else { Brush '#A5A5CA' }
        }
    }
    foreach ($pane in 'Overview','AdminPage','Library','Terminal','Activity') { $ui[$pane].Visibility='Collapsed' }
    $meta=$navPages[$name]
    $ui.Crumb.Text='Studio   /   '+$meta[0]
    $ui.PageTitle.Text=$meta[2]
    $ui.PageSubtitle.Text=$meta[3]
    if ($sections.Contains($name)) {
        $pane='AdminPage'
        $ui.PageSubtitle.Text=$sections[$name].Description
        Show-StudioSection $sections[$name]
    } elseif ($name -eq 'Dashboard') {
        $pane='Overview'
        if (-not $state.OverviewLoaded) { ReadOverview }
    } elseif ($name -in 'Activity','Terminal') { $pane=$name }
    else {
        $pane='Library'
        $ui.Search.Clear()
        Render
    }
    $ui[$pane].Visibility='Visible'
    Update-Columns
    Fade $ui[$pane]
}
$lastGroup=''
foreach ($key in $navPages.Keys) {
    $meta=$navPages[$key]
    if ($meta[0] -ne $lastGroup) {
        $label=Text $meta[0].ToUpperInvariant() 10
        $label.Foreground=Brush '#AAAAC6'
        $label.FontWeight='SemiBold'
        $label.Margin=[Windows.Thickness]::new(11,11,0,5)
        [void]$ui.Nav.Children.Add($label)
        $lastGroup=$meta[0]
    }
    $btn=Button $key
    $btn.Style=$window.Resources['StudioNav']
    $btn.Tag=$key
    $btn.ToolTip=$key
    [Windows.Automation.AutomationProperties]::SetName($btn,$key)
    $row=[Windows.Controls.StackPanel]::new()
    $row.Orientation='Horizontal'
    $icon=Text ([char][convert]::ToInt32($meta[1],16)) 15
    $icon.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets')
    $icon.Width=27
    $icon.VerticalAlignment='Center'
    $caption=Text $(if ($key -eq 'All tools') {'Tool library'} else {$key}) 13
    $caption.Foreground=Brush '#F0EFF8'
    [void]$row.Children.Add($icon)
    [void]$row.Children.Add($caption)
    $btn.Content=$row
    $btn.Add_Click({param($sender,$e) try { Page $sender.Tag } catch { Log $_.Exception.Message; Show-LaunchError $_.Exception.Message }})
    [void]$ui.Nav.Children.Add($btn)
}
$prefDir=Join-Path $logDir 'studio'
$state.Dark=(Get-Preference 'dark') -eq 'True'
$state.Animations=(Get-Preference 'motion') -ne 'False'
foreach ($tool in $tools) {
    if ((Get-Preference ('favorite-'+$tool.Name)) -eq 'True') { $state.Favorites[$tool.Name]=$true }
    $date=Get-Preference ('recent-'+$tool.Name)
    if ($date) { $state.Recent[$tool.Name]=$date }
}
if (Test-Path -LiteralPath $logPath -PathType Leaf) {
    try { $ui.Log.Text=((Get-Content -LiteralPath $logPath -Encoding UTF8 -Tail 160) -join [Environment]::NewLine)+[Environment]::NewLine } catch {}
}
$ui.Operator.Text=[Environment]::UserName
$ui.Privilege.Text=if ($admin) { 'Administrator' } else { 'Standard session' }
$ui.Elevate.Visibility=if ($admin) {'Collapsed'} else {'Visible'}
$ui.Elevate.Add_Click({ try { Start-ElevatedStudio $state.Category '' } catch { Show-LaunchError $_.Exception.Message } })
$ui.OverviewPC.Text=$env:COMPUTERNAME
$ui.RefreshOverview.Add_Click({ ReadOverview })
$ui.CollapseNav.Add_Click({
    $ui.SidebarColumn.Width=if ($ui.SidebarColumn.Width.Value) { [Windows.GridLength]::new(0) } else { [Windows.GridLength]::new(216) }
    Update-Columns
})
$ui.Theme.Add_Click({ $state.Dark=-not $state.Dark; SetTheme; Set-Preference 'dark' $state.Dark.ToString() })
$ui.Motion.ToolTip=if ($state.Animations) { 'Turn animations off' } else { 'Turn animations on' }
$ui.Motion.Add_Click({
    $state.Animations=-not $state.Animations
    $ui.Motion.ToolTip=if ($state.Animations) { 'Turn animations off' } else { 'Turn animations on' }
    Set-Preference 'motion' $state.Animations.ToString()
})
$ui.Help.Add_Click({ Show-StudioMessage 'About SUtility' "SUtility 6.0 $([char]0x00B7) Administration Studio`nBuilt by: Salman`n`nWindows PowerShell 5.1 $([char]0x00B7) Local Windows administration`n`nCtrl+K opens tool search. Favorites, recent launches and appearance preferences are saved for your Windows user." 'E946' })
$ui.Search.Add_TextChanged({
    $ui.SearchHint.Visibility=if ($ui.Search.Text.Length) {'Collapsed'} else {'Visible'}
    Render
})
$window.Add_PreviewKeyDown({param($sender,$e)
    if ($e.Key -eq 'K' -and ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control)) {
        Page 'All tools'
        [void]$ui.Search.Focus()
        $ui.Search.SelectAll()
        $e.Handled=$true
    }
})
$window.Add_SizeChanged({
    $narrow=$window.ActualWidth -lt 925
    if ($narrow -ne $state.Narrow) {
        $ui.SidebarColumn.Width=if ($narrow) { [Windows.GridLength]::new(0) } else { [Windows.GridLength]::new(216) }
        $state.Narrow=$narrow
    }
    Update-Columns
})
function Start-StudioPty([string]$exe,[string]$arguments) {
    $line='"'+$exe+'" '+$arguments
    if ([Console]::IsOutputRedirected -or [Console]::IsInputRedirected -or [Console]::IsErrorRedirected) {
        # A redirected parent can otherwise pass its pipes through to Windows PowerShell.
        # Reopen the console devices from inside the new pseudoconsole.
        $exe=Join-Path $env:SystemRoot 'System32\cmd.exe'
        $line='"'+$exe+'" /d /s /c "'+$line+' <CONIN$ >CONOUT$ 2>&1"'
    }
    return [SUtility.Pty]::new($exe,$line,100,29)
}
$ui.BeginShell.Add_Click({
    try {
        if ($state.Session -and $state.Session.Running) { [void]$ui.Console.Focus(); return }
        if (-not ('SUtility.Pty' -as [type])) { Add-Type -TypeDefinition $native -Language CSharp }
        if ($state.Session) { $state.Session.Dispose(); $state.Session=$null }
        $exe=Resolve-PowerShell
        $state.Screen=[SUtility.Screen]::new(100,29)
        $state.Session=Start-StudioPty $exe '-NoLogo -NoProfile'
        $ui.SessionTitle.Text='Windows PowerShell'
        $ui.TerminalStatus.Text='Ctrl+Shift+C copies the screen. Ctrl+Shift+V pastes.'
        $ui.Console.Text='Starting PowerShell'+[char]0x2026
        [void]$ui.Console.Focus()
        Log 'Started local PowerShell session.'
    } catch { Show-LaunchError $_.Exception.Message }
})
$window.Add_Closing({ param($sender,$e)
    if ($state.Session -and $state.Session.Running -and -not (Confirm-StudioDialog 'Exit SUtility' 'Close the active embedded terminal and exit?' 'E756')) { $e.Cancel=$true; return }
    $timer.Stop()
    if ($state.Session) { $state.Session.Dispose() }
    foreach ($job in @($state.ReadJob,$state.OverviewJob)) { if ($job) { [void]$job.BeginStop($null,$null) } }
    if ($state.Repair) { $state.Repair.Dispose() }
    foreach ($process in $state.Processes) { $process.Dispose() }
})
SetTheme
$window.Add_ContentRendered({
    if (-not $state.Started) {
        $state.Started=$true
        if ($StartView -and $sections.Contains($state.Category) -and $sections[$state.Category].Views.Contains($StartView)) { Select-StudioView $StartView }
        if ($Selection -and $StartAction) {
            try { $state.StartSelection=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Selection)) | ConvertFrom-Json } catch { Log 'The previous row selection could not be restored.' }
        }
        if ($StartAction -and $sections.Contains($state.Category) -and $sections[$state.Category].Actions.Contains($StartAction)) {
            Open-StudioForm $sections[$state.Category].Actions[$StartAction]
        }
    }
})
Page $StartPage
Log 'SUtility 6.0 workspace opened.'
[void]$window.ShowDialog()
}
