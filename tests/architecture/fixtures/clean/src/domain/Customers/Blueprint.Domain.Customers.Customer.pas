unit Blueprint.Domain.Customers.Customer;

interface

uses
  System.SysUtils;
// uses FireDAC.Comp.Client, Vcl.Forms; -- a comment, not a dependency
{ Dext.Web and Blueprint.Application.Core.Paging appear only in a comment }
(* Trysil.Context in an old-style comment *)
type
  TCustomer = class
  private
    FName: string;
  end;
const
  Hint = 'uses Vcl.Forms, Blueprint.Desktop.Core.Http;';

implementation

end.
