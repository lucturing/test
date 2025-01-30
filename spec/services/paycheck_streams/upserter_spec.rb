require 'rails_helper'

RSpec.describe PaycheckStreams::Upserter do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let!(:incoming_ach_datum) do
    create :incoming_ach_datum,
           account:,
           name: 'Francine Marcelle',
           company_external_id: 'ABC-123-XYZ',
           company_name: 'Smipsmoop',
           effective_date: today
  end
  let(:today) { Date.new(2024, 1, 1) }
  subject { described_class.new(incoming_ach_datum:) }

  before do
    mock_env_key('PAYCHECK_STREAMS_ENABLED', 'true')
    Timecop.freeze(today)
  end

  after do
    Timecop.return
  end

  describe '#process' do
    context 'when the paycheck detector does not detect a paycheck' do
      let!(:incoming_ach_datum) do
        create :incoming_ach_datum,
               account:,
               name: 'Moop Mooperson',
               company_external_id: 'ABC-123-XYZ',
               company_name: 'Smipsmoop',
               effective_date: today
      end

      it 'returns false', :aggregate_failures do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [{ paycheck: 'not detected' }]
      end

      it 'does not create a paycheck stream' do
        expect { subject.process }.not_to(change { PaycheckStream.count })
      end
    end

    context 'when the paycheck detector detects a paycheck' do
      let!(:incoming_ach_datum) do
        create :incoming_ach_datum,
               account:,
               name: 'Francine Marcelle',
               company_external_id: 'ABC-123-XYZ',
               company_name: 'Smipsmoop',
               paycheck_detected: true,
               effective_date: today
      end
      let!(:other_record) do
        create :incoming_ach_datum,
               :credit,
               account:,
               name: 'Francine Marcelle',
               company_external_id: 'ABC-123-XYZ',
               company_name: 'Smipsmoop',
               effective_date: today - 1.month,
               paycheck_detected: true
      end

      it 'creates a new paycheck stream', :aggregate_failures do
        expect(subject.process).to have_attributes(
          account:,
          id: a_kind_of(Integer),
          class: PaycheckStream,
          incoming_ach_datum_ids: a_collection_containing_exactly(
            incoming_ach_datum.id, other_record.id
          ),
          name: incoming_ach_datum.name,
          company_name: incoming_ach_datum.company_name,
          company_external_id: incoming_ach_datum.company_external_id,
          day_one: incoming_ach_datum.effective_date.day,
          first_occurrence_at: other_record.effective_date,
          latest_amount_in_cents: incoming_ach_datum.amount_in_cents,
          average_amount_in_cents: (
            incoming_ach_datum.amount_in_cents + other_record.amount_in_cents
          ).div(2.0).round,
          frequency: 'monthly',
          last_occurrence_at: incoming_ach_datum.effective_date
        )
        expect(subject.errors).to be_empty
      end

      it 'marks FTE unseen' do
        user.update(seen_ftes: ["billReserveAutomationSetup.#{account.id}"])
        subject.process
        expect(user.reload.seen_ftes).to_not include(
          "billReserveAutomationSetup.#{account.id}"
        )
      end

      context 'when the paycheck stream already exists' do
        let!(:existing_stream) do
          create :paycheck_stream,
                 account:,
                 name: 'Francine Marcelle',
                 company_external_id: 'ABC-123-XYZ',
                 company_desc: 'Smipsmoop',
                 company_name: 'Smipsmoop',
                 day_one: 3,
                 first_occurrence_at: today - 1.month,
                 frequency: 'weekly',
                 last_occurrence_at: today - 1.month
        end
        it 'updates the existing paycheck stream', :aggregate_failures do
          expect { subject.process }.to change {
            existing_stream.reload.values_at(
              :company_desc, :day_one, :first_occurrence_at, :frequency, :last_occurrence_at
            )
          }.from(
            ['Smipsmoop',
             3,
             (today - 1.month).to_date,
             'weekly',
             (today - 1.month).to_date]
          ).to(
            [incoming_ach_datum.company_desc,
             incoming_ach_datum.effective_date.day,
             other_record.effective_date,
             'monthly',
             incoming_ach_datum.effective_date]
          )
        end

        it 'runs predictions on the paycheck stream' do
          subject.process
          expect(existing_stream.reload.possible_trans.not_expired.first).to have_attributes(
            account:,
            amount_in_cents: incoming_ach_datum.amount_in_cents,
            occurred_at: existing_stream.next_occurrence_at,
            expire_on: existing_stream.next_occurrence_at + 1.day,
            name: incoming_ach_datum.company_name,
            description: incoming_ach_datum.company_desc,
            owner_id: existing_stream.owner_id,
            zeta_ownership: false,
            category: an_instance_of(Category)
          )
        end
      end
    end
  end
end
