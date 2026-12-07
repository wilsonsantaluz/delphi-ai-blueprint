object LoginForm: TLoginForm
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Delphi AI Blueprint - Sign in'
  ClientHeight = 480
  ClientWidth = 800
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poScreenCenter
  OnCreate = FormCreate
  OnKeyDown = FormKeyDown
  OnShow = FormShow
  TextHeight = 15
  object BrandCard: TRhemCard
    Left = 16
    Top = 16
    Width = 300
    Height = 448
    Title = 'Delphi AI Blueprint'
    TitleIcon = 'layers'
    Description = 'Administration console'
    Align = alLeft
    AlignWithMargins = True
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 0
    Margins.Bottom = 16
    Padding.Left = 32
    Padding.Top = 32
    Padding.Right = 32
    Padding.Bottom = 32
    TabOrder = 1
    object BrandUsers: TLabel
      Left = 32
      Top = 124
      Width = 236
      Height = 22
      AutoSize = False
      Caption = 'Users, roles and permissions'
      Transparent = True
    end
    object BrandAudit: TLabel
      Left = 32
      Top = 156
      Width = 236
      Height = 22
      AutoSize = False
      Caption = 'Audit trail and technical logs'
      Transparent = True
    end
    object BrandSessions: TLabel
      Left = 32
      Top = 188
      Width = 236
      Height = 22
      AutoSize = False
      Caption = 'Secure, expiring sessions'
      Transparent = True
    end
  end
  object Card: TRhemCard
    Left = 332
    Top = 16
    Width = 452
    Height = 448
    Title = 'Welcome back'
    TitleIcon = 'key'
    Description = 'Sign in to continue'
    Align = alClient
    AlignWithMargins = True
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 16
    Margins.Bottom = 16
    Padding.Left = 32
    Padding.Top = 32
    Padding.Right = 32
    Padding.Bottom = 32
    TabOrder = 0
    object FieldLogin: TRhemFormField
      Left = 46
      Top = 120
      Width = 360
      Height = 58
      Caption = 'Login'
      TabOrder = 0
      object EditLogin: TEdit
        Left = 12
        Top = 29
        Width = 336
        Height = 21
        BorderStyle = bsNone
        TabOrder = 0
        TextHint = 'Your login'
      end
    end
    object FieldPassword: TRhemFormField
      Left = 46
      Top = 200
      Width = 360
      Height = 58
      Caption = 'Password'
      TabOrder = 1
      object EditPassword: TEdit
        Left = 12
        Top = 29
        Width = 336
        Height = 21
        BorderStyle = bsNone
        TabOrder = 0
        PasswordChar = #9679
        TextHint = 'Your password'
      end
    end
    object ErrorBadge: TRhemStatusIndicator
      Left = 46
      Top = 272
      Width = 34
      Height = 24
      Tone = rtDanger
      Caption = 'Error'
    end
    object ButtonSignIn: TRhemButton
      Left = 46
      Top = 312
      Width = 360
      Height = 40
      Cursor = crHandPoint
      Kind = bkPrimary
      IconName = 'key'
      Caption = 'Sign in'
      TabOrder = 2
      OnClick = SignInClick
    end
    object ServerLabel: TLabel
      Left = 46
      Top = 396
      Width = 360
      Height = 22
      Alignment = taCenter
      AutoSize = False
      Caption = 'API'
      Transparent = True
    end
  end
end
