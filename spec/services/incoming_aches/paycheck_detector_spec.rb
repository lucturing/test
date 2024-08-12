require 'rails_helper'

RSpec.describe IncomingAches::PaycheckDetector do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(incoming_ach_datum:) }

  describe '#detected?' do
    context 'when the incoming_ach_data is a debit' do
      let(:incoming_ach_datum) { create :incoming_ach_datum, :debit }
      it 'returns false' do
        expect(subject.detected?).to eq false
      end
    end

    context 'when the incoming_ach_data has an ignored description' do
      let(:incoming_ach_datum) do
        create :incoming_ach_datum, company_desc: 'Cash App Bobbo McGee'
      end
      it 'returns false' do
        expect(subject.detected?).to eq false
      end
    end

    context 'when the incoming_ach_data has a paycheck description' do
      let(:incoming_ach_datum) do
        create :incoming_ach_datum, company_desc: 'Apple Cash DirDep'
      end

      it 'returns true' do
        expect(subject.detected?).to eq true
      end
    end

    context 'when the incoming_ach_data already belongs to a stream' do
      let(:stream) do
        create :paycheck_stream, account:
      end
      let(:incoming_ach_datum) do
        create :incoming_ach_datum, company_desc: 'A_DESC',
                                    paycheck_stream: stream
      end

      it 'returns true' do
        expect(subject.detected?).to eq true
      end
    end

    context 'when the incoming_ach_data has a matching paycheck stream already' do
      let!(:stream) do
        create :paycheck_stream, account: account,
                                  name: 'A_NAME',
                                  company_external_id: 'A_COMPANY'
      end

      let(:incoming_ach_datum) do
        create :incoming_ach_datum, 
          account: account,
          company_desc: 'A_DESC',
          name: 'A_NAME',
          company_external_id: 'A_COMPANY'
      end

      it 'returns true' do
        expect(subject.detected?).to eq true
      end
    end

    context 'when the incoming_ach_data has not happened on a schedule' do
      let!(:incoming_ach_datum) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'A_NAME',
               company_external_id: 'A_COMPANY',
               effective_date: 1.day.ago
      end
      let!(:similar_record) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'A_NAME',
               company_external_id: 'A_COMPANY',
               effective_date: 18.days.ago
      end
      let!(:other_similar_record) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'A_NAME',
               company_external_id: 'A_COMPANY',
               effective_date: 20.days.ago
      end

      it 'returns false', :aggregate_failures do
        expect(subject.detected_frequency).to eq(
          RecurringDeposits::ScheduleDeriver::IRREGULAR
        )
        expect(subject.detected?).to eq false
      end

      context 'but the incoming_ach_data has a paycheck description' do
        let(:incoming_ach_datum) do
          create :incoming_ach_datum, company_desc: 'Apple Cash DirDep'
        end

        it 'returns true' do
          expect(subject.detected?).to eq true
        end
      end
    end

    context 'when the incoming_ach_data happens on a schedule' do
      let!(:incoming_ach_datum) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'A_NAME',
               company_external_id: 'A_COMPANY',
               effective_date: 1.day.ago
      end
      let!(:similar_record) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'A_NAME',
               company_external_id: 'A_COMPANY',
               effective_date: 1.week.ago
      end

      it 'returns true' do
        expect(subject.detected?).to eq true
      end
    end
  end
end
