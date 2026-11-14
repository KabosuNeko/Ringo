#include "PamConversation.h"

#include <security/pam_appl.h>

#include <cstdlib>
#include <cstring>

int pamConversation(int numMsg, const struct pam_message **msg,
                    struct pam_response **resp, void *data) {
    auto *convData = static_cast<PamConversationData *>(data);
    auto *responses = static_cast<struct pam_response *>(
        calloc(static_cast<size_t>(numMsg), sizeof(struct pam_response)));
    if (responses == nullptr) {
        return PAM_BUF_ERR;
    }

    for (int i = 0; i < numMsg; ++i) {
        const int style = msg[i]->msg_style;
        if (style == PAM_ERROR_MSG || style == PAM_TEXT_INFO) {
            if (!convData->messages.isEmpty()) convData->messages += QLatin1Char('\n');
            convData->messages += QString::fromLocal8Bit(msg[i]->msg).trimmed();
        } else if (style == PAM_PROMPT_ECHO_ON) {
            for (int j = 0; j < i; ++j) free(responses[j].resp);
            free(responses);
            return PAM_CONV_ERR;
        } else if (style == PAM_PROMPT_ECHO_OFF) {
            responses[i].resp = strdup(convData->password);
            if (responses[i].resp == nullptr) {
                for (int j = 0; j < i; ++j) {
                    free(responses[j].resp);
                }
                free(responses);
                return PAM_BUF_ERR;
            }
        }
    }

    *resp = responses;
    return PAM_SUCCESS;
}
