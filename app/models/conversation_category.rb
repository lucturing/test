# == Schema Information
#
# Table name: conversation_categories
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_conversation_categories_on_name  (name)
#
class ConversationCategory < ApplicationRecord
  has_many :conversation_category_conversations
  has_many :conversation_categories,
           through: :conversation_category_conversations

  LIST = [
    '3rd party money movement',
    'AI Case Study',
    'ATM',
    'Automation+',
    'Balances',
    'Bill reserve',
    'CAB',
    'Card Decline',
    'Cards+',
    'Cash Deposit',
    'Check writing',
    'Close account',
    'Companion cards',
    'Digital Wallets',
    'Direct deposit',
    'Dispute',
    'Duplicate',
    'FAQ Needed',
    'Feature request',
    'Fraud lock',
    'Gentle Nudge',
    'Goals',
    'Interest',
    'Limits',
    'Log in',
    'Manual Review',
    'Mobile check deposit',
    'Notifications',
    'Onboarding',
    'Other',
    'Overview',
    'Pay someone ACH',
    'Pending Transactions',
    'Personal Account',
    'Physical Card',
    'Plaid',
    'Profile',
    'Referral',
    'Rules',
    'Sign-in',
    'Statements',
    'Survey',
    'Taxes+',
    'Teams',
    'Transactions',
    'Transfers are slow',
    'Transfer in/out',
    'Travel Notification',
    'VIP',
    'Virtual Card',
    'Wires',
    "Where's my card",
    'Zeta Pay',
    'Zeta+'
  ]
end
