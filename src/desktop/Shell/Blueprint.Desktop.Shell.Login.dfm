object LoginForm: TLoginForm
  Left = 0
  Top = 0
  Caption = 'Delphi AI Blueprint - Sign in'
  ClientHeight = 470
  ClientWidth = 460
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
  object Card: TRhemCard
    Left = 0
    Top = 0
    Width = 460
    Height = 470
    Title = 'Delphi AI Blueprint'
    TitleIcon = 'layers'
    Description = 'Sign in with a demo account'
    Align = alClient
    Padding.Left = 16
    Padding.Top = 16
    Padding.Right = 16
    Padding.Bottom = 16
    TabOrder = 0
    ExplicitWidth = 458
    ExplicitHeight = 462
    object ErrorBadge: TRhemStatusIndicator
      Left = 32
      Top = 268
      Width = 34
      Height = 24
      Tone = rtDanger
      Caption = 'Error'
    end
    object ServerLabel: TLabel
      Left = 32
      Top = 380
      Width = 22
      Height = 20
      Caption = 'API'
      Transparent = True
    end
    object FieldLogin: TRhemFormField
      Left = 32
      Top = 108
      Width = 396
      Height = 58
      Caption = 'Login'
      Required = True
      TabOrder = 2
    end
    object EditLogin: TEdit
      Left = 44
      Top = 130
      Width = 372
      Height = 28
      TabOrder = 0
      TextHint = 'admin'
    end
    object FieldPassword: TRhemFormField
      Left = 32
      Top = 190
      Width = 396
      Height = 58
      Caption = 'Password'
      Required = True
      TabOrder = 3
    end
    object EditPassword: TEdit
      Left = 44
      Top = 212
      Width = 372
      Height = 28
      TabOrder = 1
    end
    object ButtonSignIn: TRhemButton
      Left = 32
      Top = 312
      Width = 396
      Height = 40
      Cursor = crHandPoint
      Kind = bkPrimary
      IconName = 'key'
      Caption = 'Sign in'
      TabOrder = 4
      OnClick = SignInClick
    end
  end
end
