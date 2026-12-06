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
  OnShow = FormShow
  OnKeyDown = FormKeyDown
  object Card: TRhemCard
    Left = 0
    Top = 0
    Width = 460
    Height = 470
    Align = alClient
    Title = 'Delphi AI Blueprint'
    TitleIcon = 'layers'
    Description = 'Sign in with a demo account'
    object FieldLogin: TRhemFormField
      Left = 32
      Top = 108
      Width = 396
      Height = 62
      Caption = 'Login'
      Required = True
    end
    object EditLogin: TEdit
      Left = 44
      Top = 130
      Width = 372
      Height = 25
      TabOrder = 0
      TextHint = 'admin'
    end
    object FieldPassword: TRhemFormField
      Left = 32
      Top = 190
      Width = 396
      Height = 62
      Caption = 'Password'
      Required = True
    end
    object EditPassword: TEdit
      Left = 44
      Top = 212
      Width = 372
      Height = 25
      TabOrder = 1
    end
    object ErrorBadge: TRhemStatusIndicator
      Left = 32
      Top = 268
      Width = 396
      Height = 28
      Caption = 'Error'
      Tone = rtDanger
      Style = ssPill
    end
    object ButtonSignIn: TRhemButton
      Left = 32
      Top = 312
      Width = 396
      Height = 40
      Caption = 'Sign in'
      IconName = 'key'
      Kind = bkPrimary
      OnClick = SignInClick
    end
    object ServerLabel: TLabel
      Left = 32
      Top = 380
      Width = 396
      Height = 20
      Caption = 'API'
      Transparent = True
    end
  end
end
