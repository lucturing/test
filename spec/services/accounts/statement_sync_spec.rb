require 'rails_helper'

RSpec.describe Accounts::StatementSync do
  let!(:account) { create(:account) }
  let(:subject) { described_class.new(account: account) }

  describe '.enqueue_all' do
    it 'enqueues a job for each account' do
      expect(Accounts::StatementSyncJob).to receive(:perform_later).with(
        account_id: account.id
      )
      described_class.enqueue_all
    end
  end

  describe '#new' do
    it 'expects an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    let(:mock_a) do
      { type: 'monthly', date: '2020-08', url: 'https://www.askzeta.com/a' }
    end

    let(:mock_b) do
      { type: 'monthly', date: '2020-09', url: 'https://www.askzeta.com/b' }
    end

    it 'upserts a statement for every returned statement' do
      Timecop.freeze do
        expect(subject).to receive(:get_statements).with(
          from: 1.month.ago.beginning_of_month,
          to: 1.month.ago.beginning_of_month
        ).and_return [mock_a, mock_b]
        expect { subject.process }.to change(account.statements, :count).by(2)
      end
    end

    it 'doesnt create duplicate statements but updates existings' do
      mock_c = mock_b
      mock_c[:url] = 'https://www.askzeta.com/c'
      Timecop.freeze do
        expect(subject).to receive(:get_statements).with(
          from: 1.month.ago.beginning_of_month,
          to: 1.month.ago.beginning_of_month
        ).and_return [mock_a, mock_b, mock_c]
        expect { subject.process }.to change(account.statements, :count).by(2)
        expect(Statement.pluck(:url)).to match_array %w[
                      https://www.askzeta.com/a
                      https://www.askzeta.com/c
                    ]
      end
    end

    # no longer does this
    # it 'has the statement notify_owners when created' do
    #   statement =
    #     Statement.create(
    #       date: Date.current,
    #       url: 'https://www.askzeta.com',
    #       scope: 'monthly',
    #       account: account
    #     )
    #   expect(statement).to receive(:notify_owners)
    #   expect(account).to receive_message_chain(
    #     :statements,
    #     :create
    #   ).and_return statement
    #   expect(subject).to receive(:get_statements).with(
    #     from: 1.month.ago.beginning_of_month,
    #     to: 1.month.ago.beginning_of_month
    #   ).and_return [mock_a]
    #   subject.process
    # end
  end
end
