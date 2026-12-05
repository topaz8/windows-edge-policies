# windows-edge-policies

Collection of Microsoft Edge policies implemented as Windows Registry files.

This repository hosts my conversion of [Microsoft-Edge-Policies](https://github.com/TommyTran732/Microsoft-Edge-Policies) into registry format, and my own personal policy.

You can learn what the registry keys mean, their options, and how to define them [here](https://learn.microsoft.com/en-us/DeployEdge/microsoft-edge-policies).

## Before you begin
Make sure that you back up your registry. To do that open Powershell as Administrator and run:
```powershell
reg export "HKLM\SOFTWARE\Policies\Microsoft\Edge" ${env:USERPROFILE}\Desktop\before_edge_policy_edits_$(Get-Date -Format "yyyyMMdd-HHmmss").reg
```

Or open regedit as Administrator, navigate to `Computer\HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Edge`, then click `File -> Export`.

## Applying policies
Just double-click the registry files in this repository. It's that simple.

> [!NOTE]
> Tommy's policies are to be applied first. If you wish to use my policy, apply it after Tommy's policies. Please look through mine to see if it fits your needs before applying. You can always edit these policies or create your own, and [here](policy-editing-tips.md) is a resource that explains how you can go about that.

The intended order is:
1. Tommy/mep.reg
2. Tommy/mep-readme-recommended.reg
3. topaz/recommended.reg
4. topaz/topaz.reg (if you want to use mine. please review my policies first before blindly applying.)

## Things that aren't working
Some keys do not seem to work, specifically `VideoCaptureAllowed` and `AudioCaptureAllowed`. They will be updated if I find a fix or you may create a pull request if you know how to fix them.

Some permission settings appear to not have associated keys for them, so if you like to block everything you will have to visit the permission page and unfortunately will have to manually toggle them.

~~If you have `ProcessIsolationEnabled` set to true (and it is in these policies), PWA's may fail to launch.~~ PWA's now are able to launch with ProcessIsolationEnabled enabled. This was likely fixed in 157 or 158.

## Credits
A big thanks to [Tommy](https://github.com/TommyTran732) for [Microsoft-Edge-Policies](https://github.com/TommyTran732/Microsoft-Edge-Policies)!

Thank you to [Asterisk](https://github.com/Ast3risk-ops) for notifying me of critical policies.
