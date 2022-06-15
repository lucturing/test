# == Schema Information
#
# Table name: loss_records
#
#  id            :bigint           not null, primary key
#  category      :string           not null
#  loss_in_cents :integer          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint
#
# Indexes
#
#  index_loss_records_on_account_id  (account_id)
#  index_loss_records_on_category    (category)
#
class LossRecord < ApplicationRecord
  enum category: {
         ach: 'ach',
         mrdc: 'mrdc',
         debit_card: 'debit_card',
         dispute: 'dispute',
         other: 'other'
       }
  belongs_to :account
end
