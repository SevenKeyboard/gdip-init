#Requires AutoHotkey v1.1.35+
;==============================================================
; GdipInit — GDI+ startup/shutdown helper with exit callbacks
;
; GitHub: https://github.com/SevenKeyboard/gdip-init
; Author: SevenKeyboard Ltd. (2025)
; License: MIT License
;==============================================================
class VersionManager_GdipInit
{
    static _ := VersionManager_GdipInit._init()
    _init()    {
        global
        GDIPINIT_VERSION := "1.0.0"
    }
}
class GdipInit
{
    static _token:=0
        ,_callbackList:=[]
        ,_obmOnApplicationExit:=objBindMethod(GdipInit,"_onApplicationExit")
    shutdown(token:="")    {
        if (token=="")
            token:=this._token
        if (token)    {
            for _,fn in this._callbackList
                %fn%()
            this._callbackList:=[]
            dllCall("Gdiplus.dll\GdiplusShutdown", "UPtr",token, "Int")
            if (token==this._token)
                this._token:=0, onExit(this._obmOnApplicationExit,0)
        }
        if (hModule:=dllCall("Kernel32.dll\GetModuleHandle", "str","Gdiplus", "Ptr"))
            dllCall("Kernel32.dll\FreeLibrary", "Ptr",hModule, "Int")
    }
    startup(byRef token:="", input_:="", byRef output:="")    { ;  `input_` holds the GdiplusStartupInput struct; the underscore avoids confusion with AHK's Input command.
        static Ok:=0
        if (!dllCall("Kernel32.dll\GetModuleHandle", "Str","Gdiplus", "Ptr"))
            dllCall("Kernel32.dll\LoadLibrary", "Str","Gdiplus", "Ptr")
        if (input_=="")    {
            varSetCapacity(input_,A_PtrSize==8?24:16,0)
            ,numPut(1,&input_,0,"UInt") ;  GdiplusVersion
        }
        if (!isByRef(output))    {
            if (suppressBackgroundThread:=numGet(&input_,A_PtrSize==8?16:8,"Int")==false)
                output:=0
        }
        switch (isByRef(token))
        {
            case true:          status:=dllCall("Gdiplus.dll\GdiplusStartup", "UPtr*",token, "Ptr",&input_, "Ptr" (output==0?"":"*"),output, "Int")
            default:
                if (!this._token)    {
                    status:=dllCall("Gdiplus.dll\GdiplusStartup", "UPtr*",token, "Ptr",&input_, "Ptr" (output==0?"":"*"),output, "Int")
                    if (status==Ok)
                        this._token:=token, onExit(this._obmOnApplicationExit)
                }
        }       
        return status
    }
    onShutdown(callback, addRemove:=1)    {
        if (!isFunc(callback) && !isObject(callback))
            throw exception("Parameter #1 invalid.",-1)
        switch (addRemove)
        {
            case 1:
                for _,fn in this._callbackList    {
                    if (fn==callback)
                        return
                }
                this._callbackList.push(callback)
            case -1,0:
                temp:=(addRemove?[callback]:[])
                for _,fn in this._callbackList    {
                    if (fn!==callback)
                        temp.push(fn)
                }
                this._callbackList:=temp
        }
    }
    _onApplicationExit(exitReason, exitCode)    {
        if (this._token)
            this.shutdown(this._token)
    }
}