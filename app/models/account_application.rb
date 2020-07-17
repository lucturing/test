# == Schema Information
#
# Table name: account_applications
#
#  id                   :bigint           not null, primary key
#  product              :string           not null
#  response             :string
#  response_status_code :string
#  response_timestamp   :datetime
#  status               :string           default("pending"), not null
#  user_ids             :text             is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer
#  tp_id                :string
#
# Indexes
#
#  index_account_applications_on_account_id  (account_id)
#  index_account_applications_on_product     (product)
#  index_account_applications_on_status      (status)
#  index_account_applications_on_user_ids    (user_ids) USING gin
#

class AccountApplication < ApplicationRecord
  has_one :account

  delegate :profile, to: :user

  def users
    User.where(id: user_ids)
  end

  def valid_for_submission?
    true
  end

  def missing_submission_keys
    []
  end

  def success?
    true
  end

  def update_tp_status
    tp_client.update_from_source
  end

  def tp_client
    Treasury::Apply.new(account_application: self)
  end

  def update_from_tp
    tp_client.update_from_source
  end

  # ActivityEvent.create(event: 'account_created_as_partner', user: user)
  # ActivityEvent.create(event: 'account_denied_as_partner', user: user)
  # ActivityEvent.create(event: 'account_created_as_primary', user: user)
  # ActivityEvent.create(event: 'account_denied_as_primary', user: user)
end
