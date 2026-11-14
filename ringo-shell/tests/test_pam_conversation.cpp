// The lock screen's PAM conversation: the password goes only to the hidden
// prompt, a visible prompt (user name, OTP) fails the conversation, and PAM's
// own messages (faillock's lockout notice) are kept for the lock screen.
#include "PamConversation.h"

#include <security/pam_appl.h>

#include <cassert>
#include <cstdlib>
#include <cstring>

namespace {
int converse(PamConversationData &data, const pam_message *messages, int count, pam_response **out) {
    const pam_message *pointers[4];
    for (int i = 0; i < count; ++i) pointers[i] = &messages[i];
    return pamConversation(count, pointers, out, &data);
}

void release(pam_response *responses, int count) {
    for (int i = 0; i < count; ++i) free(responses[i].resp);
    free(responses);
}
}

int main() {
    {   // lockout notice, then the password prompt
        PamConversationData data{"hunter2", {}};
        const pam_message messages[] = {
            {PAM_ERROR_MSG, "The account is locked due to 3 failed logins."},
            {PAM_TEXT_INFO, "(9 minutes left to unlock)"},
            {PAM_PROMPT_ECHO_OFF, "Password: "},
        };
        pam_response *out = nullptr;
        assert(converse(data, messages, 3, &out) == PAM_SUCCESS);
        assert(out[0].resp == nullptr && out[1].resp == nullptr);
        assert(std::strcmp(out[2].resp, "hunter2") == 0);
        assert(data.messages == QStringLiteral("The account is locked due to 3 failed logins.\n(9 minutes left to unlock)"));
        release(out, 3);
    }
    {   // a visible prompt never receives the password
        PamConversationData data{"hunter2", {}};
        const pam_message messages[] = {
            {PAM_PROMPT_ECHO_OFF, "Password: "},
            {PAM_PROMPT_ECHO_ON, "Verification code: "},
        };
        pam_response *out = nullptr;
        assert(converse(data, messages, 2, &out) == PAM_CONV_ERR);
        assert(out == nullptr);
    }
    return 0;
}
