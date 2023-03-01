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
require 'rails_helper'

RSpec.describe Statement, type: :model do
  include ActiveJob::TestHelper

  describe '.enqueue_all_account_monthly_statements' do
    let(:month) { Date.current.month }
    let(:year) { Date.current.year }
    let!(:account) { create(:account, created_at: 1.month.ago) }
    let(:team) { account.team }

    it 'enqueues a Statements::GenerateJob with the right args' do
      expect {
        described_class.enqueue_all_account_monthly_statements(
          month: month,
          year: year
        )
      }.to enqueue_job(Statements::GenerateJob).with(
        team_id: team.id,
        month: month,
        year: year,
        skip_notifications: false
      )
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
