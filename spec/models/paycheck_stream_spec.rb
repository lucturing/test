# == Schema Information
#
# Table name: paycheck_streams
#
#  id                      :bigint           not null, primary key
#  archived_at             :datetime
#  archiver_type           :string
#  average_amount_in_cents :integer
#  cached_schedule         :jsonb
#  company_desc            :string           not null
#  company_name            :string
#  day_one                 :integer          not null
#  day_two                 :integer
#  first_occurrence_at     :date             not null
#  frequency               :string           not null
#  last_occurrence_at      :date             not null
#  latest_amount_in_cents  :integer
#  name                    :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  archiver_id             :bigint
#  company_external_id     :string           not null
#  owner_id                :bigint
#
# Indexes
#
#  index_paycheck_streams_on_account_id                       (account_id)
#  index_paycheck_streams_on_archived_at                      (archived_at)
#  index_paycheck_streams_on_archiver                         (archiver_type,archiver_id)
#  index_paycheck_streams_on_cached_schedule                  (cached_schedule) USING gin
#  index_paycheck_streams_on_company_and_name_and_account_id  (company_external_id,name,company_name,account_id) UNIQUE
#  index_paycheck_streams_on_owner_id                         (owner_id)
#
require 'rails_helper'

RSpec.describe PaycheckStream, type: :model do
  it { is_expected.to belong_to(:account) }
  it { is_expected.to belong_to(:owner).class_name('User').optional }
  it { is_expected.to have_many(:incoming_ach_data) }
  it { is_expected.to have_many(:trans).through(:incoming_ach_data) }
  it { is_expected.to have_many(:automations) }

  describe 'predictive items' do
    context 'when paychecks are enabled' do
      let(:account) { create(:account) }
      let(:paycheck_stream) do
        build(:paycheck_stream,
              :with_incoming_ach_datum,
              account:,
              latest_amount_in_cents: 1000)
      end

      before { mock_env_key('PAYCHECK_STREAMS_ENABLED', 'true') }

      it 'predicts paychecks' do
        expect { paycheck_stream.save }.to change(PredictionItem, :count).by(1)
      end

      context 'when multiple paychecks are expected within the bill reserve window' do
        before do
          Timecop.freeze(Date.new(2024, 11, 1))
        end
        after do
          Timecop.return
        end

        let(:account) do
          create(:account,
                 bill_reserve_window_days: 30)
        end
        let(:paycheck_stream) do
          build(:paycheck_stream,
                :with_incoming_ach_datum,
                frequency: 'weekly',
                day_one: 3,
                first_occurrence_at: Date.new(2024, 10, 29),
                last_occurrence_at: Date.new(2024, 10, 29),
                account:,
                latest_amount_in_cents: 1000)
        end

        it 'predicts all paychecks' do
          expect do
            paycheck_stream.save
          end.to(
            change do
              paycheck_stream.persisted? ? paycheck_stream.prediction_item.reload.possible_trans.count : 0
            end.to(4)
          )
        end
      end
    end

    context 'when paychecks are not enabled' do
      let(:paycheck_stream) do
        build(:paycheck_stream, :with_incoming_ach_datum)
      end

      before { mock_env_key('PAYCHECK_STREAMS_ENABLED', 'false') }

      it 'does not predict paychecks' do
        expect { paycheck_stream.save }.not_to change(PredictionItem, :count)
      end
    end
  end

  describe 'scopes' do
    describe '.not_promoted' do
      let!(:paycheck_stream) do
        create(:paycheck_stream)
      end

      it 'returns paycheck streams that have not been promoted' do
        expect(described_class.not_promoted).to include(paycheck_stream)
      end

      context 'when the paycheck stream has been promoted' do
        let!(:automation) { create(:automation, source: paycheck_stream) }

        it 'does not return the paycheck stream' do
          expect(described_class.not_promoted).not_to include(paycheck_stream)
        end
      end

      context 'when the automation has been deleted' do
        let!(:automation) do
          create(:automation, source: paycheck_stream, deleted_at: Time.current)
        end

        it 'returns the paycheck stream' do
          expect(described_class.not_promoted).to include(paycheck_stream)
        end
      end
    end
  end

  describe '#expire!' do
    before { mock_env_key('PAYCHECK_STREAMS_ENABLED', 'true') }

    let!(:paycheck_stream) do
      create(
        :paycheck_stream,
        latest_amount_in_cents: 100_000,
        frequency: RecurringDeposits::ScheduleDeriver::WEEKLY
      )
        .tap(&:run_predictions)
    end

    it 'archives the paycheck stream' do
      expect { paycheck_stream.expire! }.to(
        change do
          paycheck_stream.reload.archived_at
        end.from(nil)
      )
    end

    it 'resolves prediction item' do
      expect { paycheck_stream.expire! }.to(
        change { paycheck_stream.reload.prediction_item.resolved_at }.from(nil)
      )
    end

    context 'with an automation' do
      let!(:related_automation) do
        create :automation, source: paycheck_stream, activated_at: Time.current
      end

      it 'archives related automations' do
        expect { paycheck_stream.reload.expire! }.to(
          change { related_automation.reload.activated_at }.to(nil)
        )
      end

      it 'sends notifications' do
        expect { paycheck_stream.expire! }.to(
          change do
            ActivityEvent.where(
              user: related_automation.account.owners,
              event: Activity::AutomationPlus::AutomationExpired::EVENT
            ).count
          end.by(2)
        )
      end
    end
  end

  describe '#schedule' do
    before do
      Timecop.freeze(Date.new(2024, 11, 1))
    end
    after do
      Timecop.return
    end
    let(:paycheck_stream) do
      create(:paycheck_stream,
             frequency: RecurringDeposits::ScheduleDeriver::MONTHLY,
             day_one: 1,
             first_occurrence_at: Date.new(2024, 10, 1),
             last_occurrence_at: Date.new(2024, 10, 1))
    end
    context 'with no future/pending incoming ACH data' do
      it 'returns the expected schedule for the next year' do
        expect(paycheck_stream.schedule).to eq(
          [
            Date.new(2024, 11, 1),
            Date.new(2024, 12, 1),
            Date.new(2025, 1, 1),
            Date.new(2025, 2, 1),
            Date.new(2025, 3, 1),
            Date.new(2025, 4, 1),
            Date.new(2025, 5, 1),
            Date.new(2025, 6, 1),
            Date.new(2025, 7, 1),
            Date.new(2025, 8, 1),
            Date.new(2025, 9, 1),
            Date.new(2025, 10, 1),
            Date.new(2025, 11, 1)
          ].map(&:to_s)
        )
      end
    end

    context 'with a completed incoming ACH data for today' do
      it 'returns the expected schedule for the next year' do
        create(:incoming_ach_datum,
               paycheck_stream:,
               effective_date: Date.new(2024, 11, 1))
        expect(paycheck_stream.schedule).to eq(
          [
            Date.new(2024, 11, 1),
            Date.new(2024, 12, 1),
            Date.new(2025, 1, 1),
            Date.new(2025, 2, 1),
            Date.new(2025, 3, 1),
            Date.new(2025, 4, 1),
            Date.new(2025, 5, 1),
            Date.new(2025, 6, 1),
            Date.new(2025, 7, 1),
            Date.new(2025, 8, 1),
            Date.new(2025, 9, 1),
            Date.new(2025, 10, 1),
            Date.new(2025, 11, 1)
          ].map(&:to_s)
        )
      end
    end
  end

  describe '#cached_schedule' do
    it 'is populated on save' do
      paycheck_stream = build(:paycheck_stream)
      expect { paycheck_stream.save }.to(
        change do
          paycheck_stream.cached_schedule
        end.from([]).to(
          paycheck_stream.historical_and_upcoming_schedule.map(&:to_s)
        )
      )
    end
  end
end
