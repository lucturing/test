require 'rails_helper'

RSpec.describe AutomationInstances::RecurringTransferLookup do
  let(:tomorrow) { Time.current.tomorrow }
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) do
    create(:automation, account:, source:, skip_payday_generation: true)
  end
  let(:automation_rule) { create(:automation_rule, automation:) }
  let!(:automation_instance) do
    create(:automation_instance, automation_rule:, process_on: tomorrow)
  end

  subject { described_class.new(automation_instance:) }

  describe '#result' do
    context 'when the source is not a RecurringTransfer' do
      let(:source) { create(:paycheck_stream) }

      it 'returns nil' do
        expect(subject.result).to be_nil
      end
    end

    context 'when the source is not active' do
      let(:source) do
        create(:recurring_transfer,
               :skip_create_next_transfer,
               deleted_at: Time.current)
      end
      let!(:matching) { create(:transfer, process_on: tomorrow) }

      it 'returns nil' do
        expect(subject.result).to be_nil
      end
    end

    context 'when the source is a RecurringTransfer and active' do
      let(:source) { create(:recurring_transfer, :skip_create_next_transfer) }
      let!(:matching) do
        create(
          :transfer,
          recurring_transfer: source,
          process_on: tomorrow
        )
      end

      it 'returns the first transfer' do
        expect(subject.result).to eq(matching)
      end

      context 'when the transfer is already associated with an automation instance' do
        let!(:other_automation_instance) do
          create(:automation_instance,
                 automation_rule:,
                 automation:)
        end
        let!(:tx) do
          create(:tran,
                 transfer: matching,
                 related_automation_instance_id: other_automation_instance.id)
        end

        it 'returns nil' do
          expect(subject.result).to be_nil
        end
      end

      context 'when the transfer is outside the process range' do
        let(:automation_instance) do
          create(:automation_instance,
                 automation_rule:,
                 process_on: tomorrow + 2.days)
        end

        it 'still returns the transfer' do
          expect(subject.result).to eq(matching)
        end
      end

      context 'when there are multiple transfers' do
        let!(:other_matching) do
          create(:transfer,
                 recurring_transfer: source,
                 process_on: tomorrow + 1.day)
        end

        it 'returns the closest transfer to automation instance process on' do
          expect(subject.result).to eq(matching)
        end

        context 'closest transfer is already associated with an automation instance' do
          let!(:tx) do
            create(:tran,
                   transfer: matching,
                   related_automation_instance_id: automation_instance.id)
          end

          it 'returns the next closest transfer' do
            expect(subject.result).to eq(other_matching)
          end
        end
      end
    end
  end
end
