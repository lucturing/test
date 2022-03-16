# == Schema Information
#
# Table name: conversation_categories
#
#  id              :bigint           not null, primary key
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :bigint           not null
#
class ConversationCategory < ApplicationRecord
  has_many :conversation_category_conversations
  has_many :conversation_categories, through: :convo_categories

  LIST = [
    'Close account',
    'Fraud lock',
    'Debit card',
    'Transfer in/out',
    'Dispute',
    'Feature request',
    'Profile',
    'Teams',
    'Transactions',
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
    'Other'
  ]
end
