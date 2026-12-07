unit Blueprint.Desktop.Core.Records;

// Generic mapping between flat records and JSON objects, used by every
// gateway (API payloads) and by the grid binder (grid rows). A field maps to
// the snake_case of its name: DisplayName <-> "display_name". Supported field
// types: string, Integer, Int64, Boolean, Double and TArray<string>; any other
// type raises, so an unsupported record fails on first use, not silently.
// Fields missing from the JSON keep their default value.

interface

uses
  System.JSON, System.TypInfo;

type
  TJsonRecords = class
  private
    class procedure WriteFields(const AType: PTypeInfo; const AInstance: Pointer;
      const ATarget: TJSONObject); static;
    class procedure ReadFields(const AType: PTypeInfo; const AInstance: Pointer;
      const ASource: TJSONObject); static;
  public
    // The caller owns the returned object.
    class function ToJson<T>(const AValue: T): TJSONObject; static;
    class function FromJson<T>(const ASource: TJSONObject): T; static;
    // The caller owns the returned array.
    class function ArrayToJson<T>(const AValues: TArray<T>): TJSONArray; static;
    class function ArrayFromJson<T>(const ASource: TJSONArray): TArray<T>; static;
  end;

function SnakeCase(const AName: string): string;

implementation

uses
  System.SysUtils, System.Rtti, System.Generics.Collections;

function SnakeCase(const AName: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(AName) do
  begin
    C := AName[I];
    if CharInSet(C, ['A'..'Z']) then
    begin
      if I > 1 then
        Result := Result + '_';
      Result := Result + Chr(Ord(C) + 32);
    end
    else
      Result := Result + C;
  end;
end;

function IsStringArray(const AType: TRttiType): Boolean;
begin
  Result := (AType is TRttiDynamicArrayType) and
    (TRttiDynamicArrayType(AType).ElementType <> nil) and
    (TRttiDynamicArrayType(AType).ElementType.TypeKind = tkUString);
end;

function Unsupported(const AField: TRttiField): Exception;
begin
  Result := ENotSupportedException.CreateFmt(
    'Field %s: type %s is not supported by TJsonRecords.',
    [AField.Name, AField.FieldType.Name]);
end;

class procedure TJsonRecords.WriteFields(const AType: PTypeInfo;
  const AInstance: Pointer; const ATarget: TJSONObject);
var
  Context: TRttiContext;
  Field: TRttiField;
  Value: TValue;
  Items: TJSONArray;
  I: Integer;
  Name: string;
begin
  for Field in Context.GetType(AType).GetFields do
  begin
    Name := SnakeCase(Field.Name);
    Value := Field.GetValue(AInstance);
    case Field.FieldType.TypeKind of
      tkUString, tkString, tkLString, tkWString:
        ATarget.AddPair(Name, Value.AsString);
      tkInteger:
        ATarget.AddPair(Name, TJSONNumber.Create(Value.AsInteger));
      tkInt64:
        ATarget.AddPair(Name, TJSONNumber.Create(Value.AsInt64));
      tkFloat:
        ATarget.AddPair(Name, TJSONNumber.Create(Value.AsExtended));
      tkEnumeration:
        if Field.FieldType.Handle = TypeInfo(Boolean) then
          ATarget.AddPair(Name, TJSONBool.Create(Value.AsBoolean))
        else
          raise Unsupported(Field);
      tkDynArray:
        if IsStringArray(Field.FieldType) then
        begin
          Items := TJSONArray.Create;
          ATarget.AddPair(Name, Items);
          for I := 0 to Value.GetArrayLength - 1 do
            Items.Add(Value.GetArrayElement(I).AsString);
        end
        else
          raise Unsupported(Field);
    else
      raise Unsupported(Field);
    end;
  end;
end;

class procedure TJsonRecords.ReadFields(const AType: PTypeInfo;
  const AInstance: Pointer; const ASource: TJSONObject);
var
  Context: TRttiContext;
  Field: TRttiField;
  Json: TJSONValue;
  Items: TArray<string>;
  I: Integer;
begin
  if ASource = nil then
    Exit;
  for Field in Context.GetType(AType).GetFields do
  begin
    Json := ASource.GetValue(SnakeCase(Field.Name));
    if (Json = nil) or (Json is TJSONNull) then
      Continue;
    case Field.FieldType.TypeKind of
      tkUString, tkString, tkLString, tkWString:
        Field.SetValue(AInstance, Json.Value);
      tkInteger:
        Field.SetValue(AInstance, StrToIntDef(Json.Value, 0));
      tkInt64:
        Field.SetValue(AInstance, StrToInt64Def(Json.Value, 0));
      tkFloat:
        if Json is TJSONNumber then
          Field.SetValue(AInstance, TJSONNumber(Json).AsDouble);
      tkEnumeration:
        if Field.FieldType.Handle = TypeInfo(Boolean) then
        begin
          if Json is TJSONBool then
            Field.SetValue(AInstance, TJSONBool(Json).AsBoolean)
          else
            Field.SetValue(AInstance, SameText(Json.Value, 'true') or (Json.Value = '1'));
        end
        else
          raise Unsupported(Field);
      tkDynArray:
        if IsStringArray(Field.FieldType) then
        begin
          Items := nil;
          if Json is TJSONArray then
          begin
            SetLength(Items, TJSONArray(Json).Count);
            for I := 0 to TJSONArray(Json).Count - 1 do
              Items[I] := TJSONArray(Json).Items[I].Value;
          end;
          Field.SetValue(AInstance, TValue.From<TArray<string>>(Items));
        end
        else
          raise Unsupported(Field);
    else
      raise Unsupported(Field);
    end;
  end;
end;

class function TJsonRecords.ToJson<T>(const AValue: T): TJSONObject;
begin
  Result := TJSONObject.Create;
  try
    WriteFields(TypeInfo(T), @AValue, Result);
  except
    Result.Free;
    raise;
  end;
end;

class function TJsonRecords.FromJson<T>(const ASource: TJSONObject): T;
begin
  Result := Default(T);
  ReadFields(TypeInfo(T), @Result, ASource);
end;

class function TJsonRecords.ArrayToJson<T>(const AValues: TArray<T>): TJSONArray;
var
  I: Integer;
begin
  Result := TJSONArray.Create;
  try
    for I := 0 to High(AValues) do
      Result.AddElement(ToJson<T>(AValues[I]));
  except
    Result.Free;
    raise;
  end;
end;

class function TJsonRecords.ArrayFromJson<T>(const ASource: TJSONArray): TArray<T>;
var
  I: Integer;
begin
  Result := nil;
  if ASource = nil then
    Exit;
  SetLength(Result, ASource.Count);
  for I := 0 to ASource.Count - 1 do
    if ASource.Items[I] is TJSONObject then
      Result[I] := FromJson<T>(TJSONObject(ASource.Items[I]));
end;

end.
