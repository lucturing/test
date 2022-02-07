subject = 'Welcome to Zeta! 👯‍♂️'
Conversation.where(subject: subject).update_all(is_welcome: true)
