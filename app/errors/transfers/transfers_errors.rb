module Transfers
  class TransfersErrors < StandardError
    DEFAULT_MESSAGE =
      'Your transfer was returned because there was an error. Message your Concierge for next steps.'

    TRANSFERS_ERRORS = {
      'R01' => {
        message:
          "Your transfer was returned because there aren't enough funds in your account. You can try again if you'd like.",
        location: 'move_money',
        cta: 'Try again'
      },
      'R02' => {
        message:
          'Your transfer was returned because your linked account is closed. Select a different account and try again.',
        location: 'move_money',
        cta: 'Try again'
      },
      'R03' => {
        message:
          'Your transfer was returned because we could not verify the linked account. Message your Concierge for next steps.',
        location: 'new_message',
        cta: 'Message us'
      },
      'R04' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R05' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R06' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R07' => {
        message:
          'Your transfer was returned due to a dispute. Message your Concierge for next steps.',
        location: 'new_message',
        cta: 'Message us'
      },
      'R08' => {
        message:
          'This transfer was returned because of a stop payment. If you like, create a new transfer to try again.',
        location: 'move_money',
        cta: 'Create new transfer'
      },
      'R09' => {
        message:
          "Your transfer was returned because there aren't enough funds in your account. You can try again if you'd like.",
        location: 'move_money',
        cta: 'Try again'
      },
      'R10' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R11' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R12' => {
        message:
          'Your transfer was returned because the routing number no longer exists. Link your new account and create a new transfer.',
        location: 'link_account',
        cta: 'Link new institution'
      },
      'R13' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R14' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R15' => {
        message:
          "Your transfer was returned because we can't verify the owner. Please link a different account to try again.",
        location: 'link_account',
        cta: 'Link an account'
      },
      'R16' => {
        message:
          'Your transfer was returned because the account is not accepting transfers. Please link a different account to try again.',
        location: 'link_account',
        cta: 'Link an account'
      },
      'R17' => {
        message: DEFAULT_MESSAGE,
        location: 'new_message',
        cta: 'Contact concierge'
      },
      'R20' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R21' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R22' => {
        message:
          'Your transfer was returned because we could not verify the linked account. Message your Concierge for next steps.',
        location: 'new_message',
        cta: 'Message us'
      },
      'R23' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R24' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R29' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R31' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'R33' => {
        message: DEFAULT_MESSAGE, location: 'move_money', cta: 'Try again'
      },
      'generic' => {
        message:
          'Your transfer was returned because there was an error. Message your Concierge for next steps.',
        location: 'new_message',
        cta: 'Message us'
      }
    }
  end
end
