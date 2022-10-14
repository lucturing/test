require 'rails_helper'

RSpec.describe Accounts::InterestCalculatorJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account, created_at: 1.month.ago) }
  let!(:ineligible_account) { create(:account, interest_eligible: false) }

  let(:perform) { described_class.new.perform(id: account.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'triggers interest calculation' do
    calc = Accounts::InterestCalculator.new(account: account)
    expect(calc).to receive(:save)
    expect(Accounts::InterestCalculator).to receive(:new).with(
      account: account,
      month: 1.month.ago.month,
      year: 1.month.ago.year
    ).and_return calc
    perform
  end

  it 'enqueues all eligible accounts when no id specified' do
    expect(Accounts::InterestCalculatorJob).to receive(:perform_later).with(
      id: account.id,
      month: 1.month.ago.month,
      year: 1.month.ago.year
    )
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
