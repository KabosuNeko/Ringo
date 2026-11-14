#pragma once

#include <QString>

struct pam_message;
struct pam_response;

// Answers the hidden password prompt with the password from tryUnlock() and
// keeps PAM's error/info text (pam_faillock's "account is locked ...") so the
// lock screen can show it. A visible prompt (a user name, an OTP) never gets
// the password: it fails the conversation instead.
struct PamConversationData {
    const char *password;
    QString messages;
};

// The pam_conv callback; `data` is a PamConversationData. Kept apart from
// LockController so a test can drive it with fake prompts and no PAM service.
int pamConversation(int numMsg, const struct pam_message **msg,
                    struct pam_response **resp, void *data);
