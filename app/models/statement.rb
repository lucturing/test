# == Schema Information
#
# Table name: statements
#
#  id                         :bigint           not null, primary key
#  date                       :date             not null
#  processed_notifications_at :datetime
#  scope                      :string           not null
#  url                        :string           not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer          not null
#
# Indexes
#
#  index_statements_on_account_id_and_date_and_scope  (account_id,date,scope) UNIQUE
#
class Statement < ApplicationRecord
  belongs_to :account

  validates_presence_of :scope, :url, :account_id

  scope :monthly, -> { where(scope: 'monthly') }

  def notify_owners
    return if processed_notifications_at
    account.users.map do |user|
      AccountMailer.monthly_statement(user: user, statement: self).deliver
    end
    update(processed_notifications_at: Time.now.utc)
  end
end
