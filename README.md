# windows-edge-policies

Microsoft Edge policies configured for privacy and security.

## Before you begin
I recommend that you first back up your Edge registry hive. To do that in Powershell, open Powershell as Administrator and run:
```powershell
reg export "HKLM\SOFTWARE\Policies\Microsoft\Edge" ${env:USERPROFILE}\Desktop\before_edge_policy_edits_$(Get-Date -Format "yyyyMMdd-HHmmss").reg
```

If your system uses Administrator Protection, run this instead:
```powershell
reg export "HKLM\SOFTWARE\Policies\Microsoft\Edge" ${env:USERPROFILE}\..\<YOURUSER>\Desktop\before_edge_policy_edits_$(Get-Date -Format "yyyyMMdd-HHmmss").reg
```
Replace `<YOURUSER>` with your user's username. Administrator Protection uses a separate system generated admin profile on elevation that we have to back out of.

Or open regedit, navigate to `Computer\HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Edge`, then click `File -> Export`.

## Applying policies
Just double-click the registry files in this repository. It's that simple.

[edge-policies.reg](edge-policies.reg) is the main policy file. In [topaz](topaz) I keep my personal policy file. It is meant for my use only, you don't have to use it.

Policies that may cause friction for most users have their own re-configuration file, stored in [reconfigs](reconfigs), that contain the setting you may want instead of the default policy.

You may use `Configure-EdgePolicies.ps1` to automate this for you. As a bonus it will save your choices to your very own config file that you can apply after each new release. To run this script you will need to open Powershell as Administrator and run: `Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process; Configure-EdgePolicies.ps1`.

You can also double click the batch script `launch_Configure-EdgePolicies.bat` and choose `Yes` at the UAC prompt to run the powershell script.

I recommend that you instead write your own policy file that sets your choices. You can learn more about how to do this [here](policy-editing-tips.md). Please consider the privacy and security implications of your choices.

## Credits
A big thanks to [Tommy](https://github.com/TommyTran732) for [Microsoft-Edge-Policies](https://github.com/TommyTran732/Microsoft-Edge-Policies)!

Thank you to [Asterisk](https://github.com/Ast3risk-ops) for notifying me of critical policies.

Thank you to [Dracus](https://github.com/dracusvult) for notifying me of critical policies.
