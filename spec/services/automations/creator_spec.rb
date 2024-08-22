require 'rails_helper'

RSpec.describe Automations::Creator do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:stream) do
    create(
      :recurring_item_stream,
      source: account,
      flow: RecurringItemStreams::Paychecks::FLOW,
      prediction_item: create(:prediction_item)
    )
  end
  let!(:possible_trans) do
    create_list(
      :possible_tran,
      1,
      prediction_item: stream.prediction_item,
      generate_prediction_item: false,
      account:
    )
  end

  subject { described_class.new(data:, creator: user) }

  describe 'process' do
    context 'for a paycheck stream' do
      before { Timecop.freeze('2024-08-15') }
      after { Timecop.return }

      let!(:source) do
        create(
          :paycheck_stream,
          :with_incoming_ach_datum,
          account:,
          name: 'Anna Banana',
          company_desc: 'Some Paycheck Company',
          company_name: 'Some Paycheck Company',
          company_external_id: '12345',
          frequency: 'semi_monthly',
          day_one: 1,
          day_two: 15,
          first_occurrence_at: Date.today - 1.month,
          last_occurrence_at: Date.today - 2.weeks
        )
      end
      let(:data) do
        {
          name: 'Some Paycheck Company',
          amount_in_cents: 100_000,
          frequency: 'semi_monthly',
          starts_on: Date.today,
          owner_id: user.id,
          day_one: 1,
          day_two: 15,
          account_id: account.id,
          source_type: 'PaycheckStream',
          source_id: source.id
        }
      end

      context 'for valid params' do
        it 'creates an automation', :aggregate_failures do
          expect { subject.process }.to change(Paycheck, :count).by(1)
          expect(subject.automation).to have_attributes(data)
          expect(subject.errors).to be_empty
        end

        it 'promotes the paycheck stream' do
          expect { subject.process }.to(
            change do
              source.reload.automations
            end.from([]).to([subject.automation])
          )
        end

        it 'archives the paycheck stream' do
          expect { subject.process }.to change {
            source.reload.archived_at
          }.from(nil).to be_present
        end
      end
    end

    context 'for an automation disbursement source' do
      let!(:source) do
        create(
          :automation_disbursement,
          amount_in_cents: 50_00,
          source:
            create(
              :automation_rule,
              automation: create(:automation, creator: user)
            )
        )
      end
      let(:data) do
        {
          name: 'Cats r Cool',
          amount_in_cents: 50_00,
          frequency: 'weekly',
          starts_on: Date.today,
          day_one: Date.today.wday,
          owner_id: user.id,
          account_id: account.id,
          source_type: 'AutomationDisbursement',
          source_id: source.id
        }
      end

      it 'creates an automation', :aggregate_failures do
        expect { subject.process }.to change(Automation, :count).by(1)
        expect(subject.errors).to be_empty
        expect(subject.automation).to have_attributes(data)
        expect(subject.automation.type).to eq(RecurringDeposit.name)
      end
    end

    context 'from a transaction source' do
      let(:source) do
        create(
          :tran,
          account:,
          name: 'Cats r Cool',
          amount_in_cents: 50_00,
          occurred_at: Date.today
        )
      end
      let(:data) do
        {
          name: 'Cats r Cool',
          amount_in_cents: 50_00,
          frequency: 'weekly',
          starts_on: Date.today,
          day_one: Date.today.wday,
          owner_id: user.id,
          account_id: account.id,
          source_type: 'Tran',
          source_id: source.id
        }
      end

      it 'creates an automation' do
        expect { subject.process }.to change(Automation, :count).by(1)
        expect(subject.automation).to have_attributes(data)
        expect(subject.automation.type).to eq(RecurringDeposit.name)
      end
    end

    context 'from a recurring transfer source' do
      let(:counterparty) do
        create(:counterparty, :ach, name: 'Babbages Cabbages', creator: user)
      end
      let(:source) do
        create(
          :recurring_transfer,
          account:,
          to: account,
          from: counterparty,
          frequency: 'monthly',
          day_one: 1,
          month_one: 1,
          amount_in_cents: 54_00,
          creator: user
        )
      end
      let(:data) do
        {
          name: 'Babbages Cabbages',
          amount_in_cents: 54_00,
          frequency: 'monthly',
          starts_on: Date.today,
          day_one: 1,
          owner_id: user.id,
          account_id: account.id,
          source_type: 'RecurringTransfer',
          source_id: source.id
        }
      end

      it 'creates an automation' do
        expect { subject.process }.to change(Automation, :count).by(1)
        expect(subject.automation).to have_attributes(data)
        expect(subject.automation.type).to eq(RecurringDeposit.name)
      end
    end

    context 'for a paycheck (backwards compatibility)' do
      let(:data) do
        {
          name: 'My Paycheck',
          amount_in_cents: 100_000,
          frequency: 'semi_monthly',
          starts_on: Date.today,
          owner_id: user.id,
          day_one: 1,
          day_two: 15,
          account_id: account.id,
          recurring_stream_id: stream.id,
          source_type: RecurringItemStream.name,
          source_id: stream.id
        }
      end

      context 'for valid params' do
        it 'creates an automation', :aggregate_failures do
          expect { subject.process }.to change(Paycheck, :count).by(1)
          expect(subject.automation).to have_attributes(
            data.except(:recurring_stream_id)
          )
          expect(subject.automation.recurring_item_stream).to eq(stream)
        end

        it 'promotes the recurring stream' do
          expect(stream.prediction_item.possible_trans.not_expired.count).to eq(
            1
          )
          expect { subject.process }.to change { stream.reload.promoted_at? }
            .from(false)
            .to(true)
          expect(stream.prediction_item.possible_trans.not_expired.count).to eq(
            0
          )
        end
      end

      context 'with an already-promoted stream' do
        before do
          stream.promote!(
            result: create(:automation, creator: user),
            promoter: user
          )
        end

        it 'does not promote the stream' do
          expect { subject.process }.not_to(change do
            stream.reload.promoted_at?
          end)
          expect(subject.errors).to include(
            field: 'recurring_stream_id',
            error:
              "#{user.first_name} already automated this vendor. Select a different vendor to continue."
          )
        end
      end

      context 'with no recurring stream provided' do
        let(:data) do
          {
            name: 'My Paycheck',
            amount_in_cents: 100_000,
            frequency: 'semi_monthly',
            starts_on: Date.today,
            owner_id: user.id,
            day_one: 1,
            day_two: 15,
            account_id: account.id
          }
        end
        it 'creates a paycheck with a new stream' do
          expect { subject.process }.to change(RecurringItemStream, :count).by(
            1
          )
          expect(subject.automation.recurring_item_stream).to be_present
        end
      end

      context 'replacing an existing paycheck' do
        # tuesday
        before { Timecop.freeze('2023-09-19') }
        after { Timecop.return }
        let(:today) { Date.parse('2023-09-19') }
        let(:data) do
          {
            name: 'My Paycheck',
            amount_in_cents: 100_000,
            frequency: 'weekly',
            starts_on: today,
            owner_id: user.id,
            day_one: 4, # tomorrow
            account_id: account.id,
            automation_id_to_replace: existing_paycheck.id
          }
        end

        let!(:existing_paycheck) do
          create(
            :automation,
            :with_stream,
            :with_rules,
            account:,
            name: 'Old Paycheck',
            recurring_item_stream: stream,
            source: stream
          )
        end

        before { stream.promote!(result: existing_paycheck, promoter: user) }

        it 'creates a new paycheck and deletes the old one',
           :aggregate_failures do
          expect { subject.process }.to change(Paycheck, :count).by(1)
          new_paycheck = subject.automation
          expect(new_paycheck.name).to eq('My Paycheck')
          expect(new_paycheck.deleted_at).to be_nil
          expect(new_paycheck.recurring_item_stream).to eq stream
          expect(new_paycheck.source).to eq stream
          expect(existing_paycheck.recurring_item_stream).to eq stream
          expect(existing_paycheck.reload.deleted_at).not_to be_nil
        end

        it 'schedules the next date on the requested day' do
          subject.process
          expect(subject.automation.starts_on).to eq(today)
          expect(subject.automation.next_predicted_date).to eq(today + 1.day)
        end

        context 'new paycheck has a non-recurring-item-stream source' do
          let(:source) do
            create(
              :tran,
              account:,
              name: 'Cats r Cool',
              amount_in_cents: 50_00,
              occurred_at: Date.today
            )
          end
          let(:data) do
            {
              name: 'Cats r Cool',
              amount_in_cents: 50_00,
              frequency: 'weekly',
              starts_on: Date.today,
              day_one: Date.today.wday,
              owner_id: user.id,
              account_id: account.id,
              source_type: 'Tran',
              source_id: source.id,
              automation_id_to_replace: existing_paycheck.id
            }
          end

          it 'creates a new paycheck and deletes the old one',
             :aggregate_failures do
            expect { subject.process }.to change(Automation, :count).by(1)
            new_paycheck = subject.automation
            expect(new_paycheck.name).to eq('Cats r Cool')
            expect(new_paycheck.deleted_at).to be_nil
            expect(new_paycheck.recurring_item_stream).to be_nil
            expect(new_paycheck.source).to eq source
            expect(existing_paycheck.recurring_item_stream).to eq stream
            expect(existing_paycheck.reload.deleted_at).not_to be_nil
          end

          it 'un-promotes the old stream' do
            expect { subject.process }.to(
              change do
                existing_paycheck.recurring_item_stream.reload.promoted?
              end
                .from(true)
                .to(false)
            )
          end
        end

        context 'old paycheck was recently processed' do
          let!(:existing) do
            create(
              :automation_instance,
              :sent,
              automation: existing_paycheck,
              automation_rule: existing_paycheck.automation_rules.first,
              process_on: 1.day.ago
            )
          end

          it 'creates a new paycheck and deletes the old one',
             :aggregate_failures do
            expect { subject.process }.to change(Paycheck, :count).by(1)
            new_paycheck = subject.automation
            expect(new_paycheck.name).to eq('My Paycheck')
            expect(new_paycheck.deleted_at).to be_nil
            expect(existing_paycheck.recurring_item_stream).to eq stream

            expect(existing_paycheck.reload.deleted_at).not_to be_nil
          end

          it 'schedules the next date a safe distance away from the last processed date' do
            subject.process
            expect(subject.automation.starts_on).to eq(
              existing.process_on + 5.days
            )
            expect(subject.automation.next_predicted_date).to eq(
              1.week.from_now.to_date + 1.day
            )
          end
        end

        context 'old automation source is a RecurringTransfer' do
          let(:counterparty) do
            create(
              :counterparty,
              :ach,
              name: 'Babbages Cabbages',
              creator: user
            )
          end
          let(:recurring_transfer) do
            create(
              :recurring_transfer,
              account:,
              to: account,
              from: counterparty,
              frequency: 'monthly',
              day_one: 1,
              amount_in_cents: 54_00,
              creator: user
            )
          end

          let!(:existing_paycheck) do
            create(
              :automation,
              :with_rules,
              account:,
              name: 'Old Paycheck',
              recurring_item_stream: nil,
              source: recurring_transfer
            )
          end

          it 'creates a new paycheck and deletes the old one',
             :aggregate_failures do
            expect { subject.process }.to change(Automation, :count).by(1)
            new_paycheck = subject.automation.reload
            expect(subject.errors).to be_empty
            expect(new_paycheck.name).to eq('My Paycheck')
            expect(new_paycheck.deleted_at).to be_nil
            expect(new_paycheck.source).to_not eq recurring_transfer
            expect(existing_paycheck.recurring_item_stream).to be_nil
            expect(existing_paycheck.reload.deleted_at).not_to be_nil
          end

          context 'when edited by a user that does not own the counterparty' do
            let(:counterparty) do
              create(
                :counterparty,
                :ach,
                name: 'Babbages Cabbages',
                creator: partner
              )
            end
            let(:recurring_transfer) do
              create(
                :recurring_transfer,
                account:,
                to: account,
                from: counterparty,
                frequency: 'monthly',
                day_one: 1,
                amount_in_cents: 54_00,
                creator: partner
              )
            end

            it 'returns an error', :aggregate_failures do
              expect { subject.process }.to_not change(Automation, :count)
              expect(subject.errors).to eq(
                [
                  {
                    field: 'amount_in_cents',
                    error:
                      "Only #{partner.first_name} can edit this automation."
                  }
                ]
              )
            end
          end
        end
      end
    end
  end
end
