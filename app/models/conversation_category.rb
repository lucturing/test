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
    'Card Decline',
    'Close account',
    'Fraud lock',
    'Transfer in/out',
    'Dispute',
    'Direct deposit',
    'Feature request',
    'Gentle Nudge',
    'Log in',
    'Profile',
    'Plaid',
    'Teams',
    'Transactions',
    'Travel Notification',
    'Balances',
    'Wires',
    'Check writing',
    'Pay someone ACH',
    'Referral',
    'Overview',
    'Onboarding',
    'Sign-in',
    'Rules',
    'Goals',
    'Bill reserve',
    'Statements',
    'Mobile check deposit',
    'Companion cards',
    'Notifications',
    '3rd party money movement',
    'Other',
    'Virtual Card',
    'Physical Card',
    "Where's my card",
    'Survey',
    'CAB',
    'Digital Wallets',
    'Personal Account',
    'Interest'
  ]
end
