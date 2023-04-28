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
    'Automation+',
    'Balances',
    'Bill reserve',
    'CAB',
    'Card Decline',
    'Cards+',
    'Check writing',
    'Close account',
    'Companion cards',
    'Digital Wallets',
    'Direct deposit',
    'Dispute',
    'Feature request',
    'Fraud lock',
    'Gentle Nudge',
    'Goals',
    'Interest',
    'Log in',
    'Mobile check deposit',
    'Notifications',
    'Onboarding',
    'Other',
    'Overview',
    'Pay someone ACH',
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
    'Transfer in/out',
    'Travel Notification',
    'Virtual Card',
    'Wires',
    "Where's my card"
  ]
end
