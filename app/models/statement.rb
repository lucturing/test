# == Schema Information
#
# Table name: statements
#
#  id                         :bigint           not null, primary key
#  access_token               :string
#  date                       :date             not null
#  name                       :string
#  original_url               :string
#  processed_notifications_at :datetime
#  scope                      :string           not null
#  url                        :string           not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer          not null
#
# Indexes
#
#  index_statements_on_access_token                   (access_token)
#  index_statements_on_account_id_and_date_and_scope  (account_id,date,scope) UNIQUE
#
class Statement < ApplicationRecord
  belongs_to :account

  validates_presence_of :scope, :url, :account_id

  scope :monthly, -> { where(scope: 'monthly') }
  before_create :set_access_token

  def self.enqueue_all_account_monthly_statements(
    month:,
    year:,
    skip_notifications: false
  )
    start_of_cycle = Date.parse("#{year}-#{month}-01")
    Account
      .fbo
      .where('created_at <= ?', start_of_cycle.end_of_month)
      .where(
        'closed_at is null OR closed_at >= ?',
        start_of_cycle.beginning_of_month
      )
      .pluck(:id)
      .map do |a_id|
        Statements::GenerateJob.perform_later(
          account_id: a_id,
          month: month,
          year: year,
          skip_notifications: skip_notifications
        )
      end
  end

  def notify_owners
    return if processed_notifications_at
    account.users.map do |user|
      AccountMailer.monthly_statement(user: user, statement: self).deliver
    end
    update(processed_notifications_at: Time.now.utc)
  end

  def set_access_token
    self.access_token = SecureRandom.hex unless access_token
  end

  def needs_proxied?
    url.to_s.include?('treasuryprime.com')
  end

  def display_url
    unless needs_proxied?
      return SecureFiles::StatementsUploader.get_url_for(url)
    end
    host = ENV.fetch('HOST')
    unless host.include?('http')
      host = host.include?('localhost') ? "http://#{host}" : "https://#{host}"
    end
    "#{host}/files/statement?id=#{id}&token=#{access_token}"
  end
end
