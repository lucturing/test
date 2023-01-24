require 'rails_helper'

RSpec.describe FboMigration::Migrators::Bills do
  # let(:user) { create :user, :with_partner }
  # let(:partner) { user.onboarding_partner }
  # let!(:miser_account) do
  #   create :account, :miser, owners: [user, partner], migrated_to: fbo_account
  # end
  # let!(:fbo_account) { create :account, owners: [user, partner] }
  # let!(:bills) { create_list :bill, 3, account: miser_account }
  # subject { described_class.new(user: user, from_account: miser_account) }
  # describe '#process' do
  #   it 'is true' do
  #     expect(subject.process).to be true
  #   end
  #   it 'does not destroy existing bills' do
  #     expect { subject.process }.to_not(
  #       change { bills.map { |b| b.reload.active? } }
  #     )
  #   end
  #   it 'copies existing bills to new account' do
  #     expect { subject.process }.to(
  #       change { fbo_account.bills.count }.from(0).to(3)
  #     )
  #   end
  #   context 'when bills have bill counterparties', :include_vault_client do
  #     let(:bcp_1) do
  #       create :bill_counterparty,
  #              name: 'Deleted',
  #              creator: user,
  #              account: miser_account,
  #              deleted_at: Date.current,
  #              street_address_1: '123 Main St',
  #              city: 'Brooklyn',
  #              state: 'NY',
  #              zipcode: '11231'
  #     end
  #     let!(:deleted_bill) do
  #       create :bill,
  #              account: miser_account,
  #              bill_counterparty: bcp_1,
  #              deleted_at: Date.current
  #     end
  #     let(:bcp_2) do
  #       create :bill_counterparty,
  #              name: 'Not deleted',
  #              creator: user,
  #              account: miser_account,
  #              street_address_1: '123 Main St',
  #              city: 'Brooklyn',
  #              state: 'NY',
  #              zipcode: '11231'
  #     end
  #     let!(:bill_with_bcp) do
  #       create :bill, account: miser_account, bill_counterparty: bcp_2
  #     end
  #     let(:external_account) { create :external_account, creator: user }
  #     let!(:bill_without_bcp) do
  #       create :bill, account: miser_account, source: external_account
  #     end
  #     it 'does not delete bills' do
  #       expect { subject.process }.to_not(
  #         change { [bcp_1.reload.active?, bcp_2.reload.active?] }
  #       )
  #     end
  #     it 'copies active bills to the new FBO account' do
  #       expect { subject.process }.to(
  #         change do
  #           [
  #             bill_with_bcp.reload.migrated_to,
  #             bill_without_bcp.reload.migrated_to
  #           ]
  #         end
  #       )
  #     end
  #     it 'copies active bills bcps to new account', :aggregate_failures do
  #       subject.process
  #       expect(fbo_account.reload.bill_counterparties).to contain_exactly(
  #         an_object_having_attributes(
  #           name: 'Not deleted',
  #           deleted_at: nil,
  #           creator: user
  #         )
  #       )
  #     end
  #     it 'does not delete external accounts' do
  #       expect { subject.process }.to_not(
  #         change { external_account.reload.persisted? }.from(true)
  #       )
  #       expect(bill_without_bcp.source).to eq external_account
  #     end
  #     it 'is idempotent', :aggregate_failures do
  #       expect { subject.process }.to change {
  #           [Bill.count, BillCounterparty.count]
  #         }
  #         .from([6, 2])
  #         .to([11, 3])
  #       expect do
  #         described_class.new(user: partner, from_account: miser_account)
  #           .process
  #       end.to_not(change { [Bill.count, BillCounterparty.count] })
  #     end
  #     context 'with a TP error registering new BCP' do
  #       let(:bill_counterparty_get_response) do
  #         Vault::Responses::Generic.new(
  #           OpenStruct.new(status: 500, body: nil)
  #         )
  #       end
  #       it 'does not move any bills to new account', :aggregate_failures do
  #         expect { subject.process }.to_not(
  #           change { bills.map { |b| b.reload.active? } }.from(
  #             [true, true, true]
  #           )
  #         )
  #         expect { subject.process }.to_not(
  #           change { fbo_account.reload.bills.count }.from(0)
  #         )
  #       end
  #       it 'does not move any bill counterparties to new account',
  #          :aggregate_failures do
  #         expect { subject.process }.to_not(
  #           change { [bcp_1.reload.active?, bcp_2.reload.active?] }
  #         )
  #         expect(fbo_account.reload.bill_counterparties).to be_empty
  #       end
  #       it 'creates an error log' do
  #         subject.process
  #         expect(ErrorLog.last).to have_attributes(
  #           source: bcp_2,
  #           message: 'Could not migrate bill counterparty.',
  #           location: "#{described_class.name}#process"
  #         )
  #       end
  #     end
  #   end
  # end
end
