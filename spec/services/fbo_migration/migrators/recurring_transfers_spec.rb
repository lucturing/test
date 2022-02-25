require 'rails_helper'

RSpec.describe FboMigration::Migrators::RecurringTransfers do
  # let(:user) { create :user }
  # let!(:miser_account) do
  #   create :account, :miser, owners: [user], migrated_to: fbo_account
  # end
  # let!(:fbo_account) { create :account, owners: [user] }
  # let!(:rt) do
  #   create :recurring_transfer,
  #          creator: user,
  #          account: miser_account,
  #          from: from,
  #          to: to
  # end
  # let!(:upcoming_transfer) do
  #   create(
  #     :transfer,
  #     status: 'hold',
  #     tp_id: nil,
  #     process_on: 1.day.from_now,
  #     processed_at: nil,
  #     recurring_transfer: rt,
  #     from: from,
  #     to: to,
  #     amount_in_cents: 10_000,
  #     creator: user
  #   )
  # end
  # let!(:processed_transfer) do
  #   create(
  #     :transfer,
  #     status: 'sent',
  #     process_on: Date.current,
  #     processed_at: Date.current,
  #     recurring_transfer: rt,
  #     from: from,
  #     to: to,
  #     amount_in_cents: 10_000,
  #     creator: user
  #   )
  # end
  # subject { described_class.new(user: user, from_account: miser_account) }
  # describe '#process' do
  #   let(:nowish) { Time.current.beginning_of_minute }
  #   shared_examples 'a successful migration' do
  #     it 'is true', :aggregate_failures do
  #       expect(subject.process).to be true
  #       expect(subject.errors).to be_blank
  #     end
  #     it 'archives the existing recurring transfer', :aggregate_failures do
  #       Timecop.freeze(nowish) do
  #         expect { subject.process }.to(
  #           change { rt.reload.deleted_at }.from(nil).to(nowish)
  #         )
  #       end
  #     end
  #     it 'creates a new recurring transfer' do
  #       expect { subject.process }.to(change { RecurringTransfer.count }.by(1))
  #       expect(RecurringTransfer.last).to have_attributes(
  #         account: fbo_account,
  #         creator: user,
  #         from: from.is_a?(Counterparty) ? from : from.migrated_to,
  #         to: to.is_a?(Counterparty) ? to : to.migrated_to
  #       )
  #     end
  #     it 'records the migration' do
  #       expect { subject.process }.to(
  #         change { rt.reload.migrated_to }
  #           .from(nil)
  #           .to(
  #             an_object_having_attributes(
  #               class: RecurringTransfer,
  #               account: fbo_account,
  #               creator: user,
  #               from: from.is_a?(Counterparty) ? from : from.migrated_to,
  #               to: to.is_a?(Counterparty) ? to : to.migrated_to
  #             )
  #           )
  #       )
  #     end
  #     it 'cancels upcoming transfers' do
  #       expect { subject.process }.to(
  #         change { Transfer.find_by(id: upcoming_transfer.id) }
  #           .from(upcoming_transfer)
  #           .to(nil)
  #       )
  #       expect(processed_transfer.reload.persisted?).to be true
  #     end
  #   end
  #   context 'from counterparty to account' do
  #     let(:from) { create :counterparty, creator: user }
  #     let(:to) { miser_account }
  #     it_behaves_like 'a successful migration'
  #   end
  #   context 'from account to counterparty' do
  #     let(:from) { miser_account }
  #     let(:to) { create :counterparty, creator: user }
  #     it_behaves_like 'a successful migration'
  #   end
  #   context 'from account to goal' do
  #     let(:from) { miser_account }
  #     let(:to) do
  #       create :goal,
  #              account: miser_account,
  #              creator: user,
  #              migrated_to: migrated_to
  #     end
  #     let!(:migrated_to) { create(:goal, account: fbo_account, creator: user) }
  #     it_behaves_like 'a successful migration'
  #     context 'when goals have not been migrated yet' do
  #       let(:migrated_to) { nil }
  #       it 'is false', :aggregate_failures do
  #         expect(subject.process).to be false
  #         expect(subject.errors).to contain_exactly(
  #           'Could not save newly migrated recurring transfer - failed to find new to object'
  #         )
  #       end
  #     end
  #   end
  #   context 'from goal to account' do
  #     let(:from) do
  #       create :goal,
  #              account: miser_account,
  #              creator: user,
  #              migrated_to: migrated_to_1
  #     end
  #     let(:to) do
  #       create :goal,
  #              account: miser_account,
  #              creator: user,
  #              migrated_to: migrated_to_2
  #     end
  #     let!(:migrated_to_1) do
  #       create(:goal, account: fbo_account, creator: user)
  #     end
  #     let!(:migrated_to_2) do
  #       create(:goal, account: fbo_account, creator: user)
  #     end
  #     it_behaves_like 'a successful migration'
  #     context 'when goals have not been migrated yet' do
  #       let(:migrated_to_1) { nil }
  #       it 'is false', :aggregate_failures do
  #         expect(subject.process).to be false
  #         expect(subject.errors).to contain_exactly(
  #           'Could not save newly migrated recurring transfer - failed to find new from object'
  #         )
  #       end
  #     end
  #   end
  # end
end
