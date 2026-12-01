#!/usr/bin/env python3
"""Builds TextFox's shared shortcuts: make-shortcut.py <out> [send|autoreply|charger|wifi|bluetooth].
"send" is TextFox Send (Get Due TextFox Macros → for each: message, recipients, Send Message); the
others start from their own automation, which the file carries. Writes an unsigned file; sign it with
`shortcuts sign -m people-who-know-me -i <in> -o "TextFox Charger.shortcut"` (the file name becomes the
shortcut's name), add it on the iPhone, then Share → Copy iCloud Link and put the link in
AutomationViews.swift. The shared links in the app are the source of truth."""
import plistlib, sys, uuid

BUNDLE, TEAM, APP = "app.kodekid.textfox", "F545QS7GV6", "TextFox"

def uid(): return str(uuid.uuid4()).upper()

def intent(name, uuid_, **params):
    p = {"AppIntentDescriptor": {"BundleIdentifier": BUNDLE, "Name": APP, "TeamIdentifier": TEAM,
                                 "AppIntentIdentifier": name, "ActionRequiresAppInstallation": True},
         "UUID": uuid_, **params}
    return {"WFWorkflowActionIdentifier": f"{BUNDLE}.{name}", "WFWorkflowActionParameters": p}

def output(uuid_, name): return {"Type": "ActionOutput", "OutputUUID": uuid_, "OutputName": name}
def attach(value): return {"Value": value, "WFSerializationType": "WFTextTokenAttachment"}
def text(value): return {"Value": {"string": "￼", "attachmentsByRange": {"{0, 1}": value}}, "WFSerializationType": "WFTextTokenString"}
repeat_item = {"Type": "Variable", "VariableName": "Repeat Item"}

def send_each(list_uuid, list_name):
    """Repeat with each macro in the list: its message and recipients, then Send Message."""
    msg, rcp, group = uid(), uid(), uid()
    return [
        {"WFWorkflowActionIdentifier": "is.workflow.actions.repeat.each",
         "WFWorkflowActionParameters": {"WFInput": attach(output(list_uuid, list_name)), "GroupingIdentifier": group, "WFControlFlowMode": 0}},
        intent("GetMessageIntent", msg, macro=attach(repeat_item)),
        intent("GetRecipientsIntent", rcp, macro=attach(repeat_item)),
        {"WFWorkflowActionIdentifier": "is.workflow.actions.sendmessage",
         "WFWorkflowActionParameters": {"WFSendMessageContent": text(output(msg, "Message")),
                                        "WFSendMessageActionRecipients": attach(output(rcp, "Recipients")),
                                        "ShowWhenRun": False, "UUID": uid()}},
        {"WFWorkflowActionIdentifier": "is.workflow.actions.repeat.each",
         "WFWorkflowActionParameters": {"GroupingIdentifier": group, "WFControlFlowMode": 2, "UUID": uid()}},
    ]

def shortcut_input(prop, coerce=False):
    """A property of the message that started the automation (Shortcut Input › Sender / Content)."""
    agg = [{"Type": "WFCoercionVariableAggrandizement", "CoercionItemClass": "WFMessageContentItem"}] if coerce else []
    return {"Type": "ExtensionInput", "Aggrandizements": agg + [{"Type": "WFPropertyVariableAggrandizement", "PropertyName": prop}]}

# The automation each shortcut carries (iOS 27 keeps it in the shortcut; shared links include it,
# switched off on the receiving iPhone until the user turns it on).
TRIGGERS = {
    "send": {"WFTriggerIdentifier": "WFNotificationTrigger", "WFTriggerSerializedParameters": {
        "SelectedApps": {"BundleIdentifier": BUNDLE, "Name": APP, "TeamIdentifier": TEAM},
        "Conditions": {"Value": {"WFActionParameterFilterTemplates": [], "WFActionParameterFilterPrefix": 1, "WFContentPredicateBoundedDate": False},
                       "WFSerializationType": "WFContentPredicateTableTemplate"}}},
    # A message automation needs a Sender or Message Contains filter; the user sets it after adding.
    "autoreply": {"WFTriggerIdentifier": "WFMessageTrigger", "WFTriggerSerializedParameters": {}},
    "charger": {"WFTriggerIdentifier": "WFPlugInTrigger", "WFTriggerSerializedParameters": {"WFConnectionType": "both"}},
    "wifi": {"WFTriggerIdentifier": "WFWifiTrigger", "WFTriggerSerializedParameters": {"WFConnectionType": "both"}},
    "bluetooth": {"WFTriggerIdentifier": "WFBluetoothTrigger", "WFTriggerSerializedParameters": {"WFBluetoothConnectionType": "both"}},
}

kind = sys.argv[2] if len(sys.argv) > 2 else "send"
if kind == "send":
    due = uid()
    actions = [intent("GetDueMacrosIntent", due)] + send_each(due, "Due Macros")
elif kind == "autoreply":
    reply, group = uid(), uid()
    actions = [
        intent("AutoReplyIntent", reply, sender=text(shortcut_input("Sender", True)), message=text(shortcut_input("Content", True))),
        {"WFWorkflowActionIdentifier": "is.workflow.actions.conditional",
         "WFWorkflowActionParameters": {"WFInput": {"Type": "Variable", "Variable": attach(output(reply, "TextFox Auto-Reply"))},
                                        "WFCondition": 100, "GroupingIdentifier": group, "WFControlFlowMode": 0, "UUID": uid()}},
        {"WFWorkflowActionIdentifier": "is.workflow.actions.sendmessage",
         "WFWorkflowActionParameters": {"WFSendMessageContent": text(output(reply, "TextFox Auto-Reply")),
                                        "WFSendMessageActionRecipients": attach(shortcut_input("Sender")),
                                        "ShowWhenRun": False, "UUID": uid()}},
        {"WFWorkflowActionIdentifier": "is.workflow.actions.conditional",
         "WFWorkflowActionParameters": {"GroupingIdentifier": group, "WFControlFlowMode": 2, "UUID": uid()}},
    ]
elif kind == "wifi":
    net, got = uid(), uid()
    actions = [
        {"WFWorkflowActionIdentifier": "is.workflow.actions.getwifi",
         "WFWorkflowActionParameters": {"WFNetworkDetailsNetwork": "Wi-Fi", "WFWiFiDetail": "Network Name", "UUID": net}},
        intent("GetTriggerMacrosIntent", got, kind="wifi", network=text(output(net, "Network Details"))),
    ] + send_each(got, "Trigger Macros")
else:  # charger, bluetooth
    got = uid()
    actions = [intent("GetTriggerMacrosIntent", got, kind=kind)] + send_each(got, "Trigger Macros")

shortcut = {
    "WFWorkflowActions": actions,
    "WFWorkflowTriggers": [dict(TRIGGERS[kind], WFTriggerUUID=uid())],
    "WFWorkflowClientVersion": "2607.0.2",
    "WFWorkflowMinimumClientVersion": 900,
    "WFWorkflowMinimumClientVersionString": "900",
    "WFWorkflowIcon": {"WFWorkflowIconStartColor": 4292093695, "WFWorkflowIconGlyphNumber": 61440},
    "WFWorkflowImportQuestions": [],
    "WFWorkflowInputContentItemClasses": [],
    "WFWorkflowOutputContentItemClasses": [],
    "WFWorkflowTypes": [],
    "WFQuickActionSurfaces": [],
    "WFWorkflowHasShortcutInputVariables": False,
    "WFWorkflowHasOutputFallback": False,
}
with open(sys.argv[1], "wb") as f: plistlib.dump(shortcut, f, fmt=plistlib.FMT_BINARY)
