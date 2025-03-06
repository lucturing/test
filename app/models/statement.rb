# == Schema Information
#
# Table name: statements
#
#  id                         :bigint           not null, primary key
#  access_token               :string
#  date                       :date             not null
#  external_url               :string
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

  scope :monthly, -> { where(scope: %w[monthly monthly_statement]) }
  scope :tax, -> { where(scope: 'tax_document') }
  before_create :set_access_token

  def self.enqueue_all_account_monthly_statements(
    month:,
    year:
  )
    start_of_cycle = DateTime.parse("#{year}-#{month}-01").beginning_of_month

    Account.not_demo.where(
      'accounts.created_at <= ?', start_of_cycle.end_of_month
    ).where(
      'accounts.closed_at is null OR accounts.closed_at >= ?', start_of_cycle
    ).pluck(:id).map do |account_id|
      Statements::GenerateJob.perform_later(
        account_id:,
        month:,
        year:
      )
    end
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
