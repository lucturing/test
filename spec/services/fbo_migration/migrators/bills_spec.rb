require 'rails_helper'

RSpec.describe FboMigration::Migrators::Bills do
  let(:user) { create :user }
  let!(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end
  let!(:fbo_account) { create :account, :fbo, owners: [user] }
  let!(:bills) { create_list :bill, 3, account: miser_account }

  subject { described_class.new(user: user, from_account: miser_account) }

  describe '#migrate!' do
    it 'is true' do
      expect(subject.migrate!).to be true
    end

    it 'destroys existing bills' do
      expect { subject.migrate! }.to(
        change { bills.map { |b| b.reload.active? } }
          .from([true, true, true])
          .to([false, false, false])
      )
    end

    it 'copies existing bills to new account' do
      expect { subject.migrate! }.to(
        change { fbo_account.bills.count }.from(0).to(3)
      )
    end

    context 'when bills have bill counterparties', :include_vault_client do
      let(:bcp_1) do
        create :bill_counterparty,
               name: 'Deleted',
               creator: user,
               account: miser_account,
               deleted_at: Date.current,
               street_address_1: '123 Main St',
               city: 'Brooklyn',
               state: 'NY',
               zipcode: '11231'
      end
      let!(:deleted_bill) do
        create :bill,
               account: miser_account,
               bill_counterparty: bcp_1,
               deleted_at: Date.current
      end
      let(:bcp_2) do
        create :bill_counterparty,
               name: 'Not deleted',
               creator: user,
               account: miser_account,
               street_address_1: '123 Main St',
               city: 'Brooklyn',
               state: 'NY',
               zipcode: '11231'
      end
      let!(:bill_with_bcp) do
        create :bill, account: miser_account, bill_counterparty: bcp_2
      end
      let(:external_account) { create :external_account, creator: user }
      let!(:bill_without_bcp) do
        create :bill, account: miser_account, source: external_account
      end

      it 'copies active bills bcps to new account', :aggregate_failures do
        expect { subject.migrate! }.to(
          change { [bcp_1.reload.active?, bcp_2.reload.active?] }
            .from([false, true])
            .to([false, false])
        )

        expect(fbo_account.reload.bill_counterparties).to contain_exactly(
          an_object_having_attributes(
            name: 'Not deleted',
            deleted_at: nil,
            creator: user
          )
        )
      end

      it 'does not delete external accounts' do
        expect { subject.migrate! }.to_not(
          change { external_account.reload.persisted? }.from(true)
        )
        expect(bill_without_bcp.source).to eq external_account
      end

      context 'with a TP error registering new BCP' do
        let(:bill_counterparty_get_response) do
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(status: 500, body: nil)
          )
        end

        it 'does not move any bills to new account', :aggregate_failures do
          expect { subject.migrate! }.to_not(
            change { bills.map { |b| b.reload.active? } }.from(
              [true, true, true]
            )
          )

          expect { subject.migrate! }.to_not(
            change { fbo_account.reload.bills.count }.from(0)
          )
        end

        it 'does not move any bill counterparties to new account',
           :aggregate_failures do
          expect { subject.migrate! }.to_not(
            change { [bcp_1.reload.active?, bcp_2.reload.active?] }
          )

          expect(fbo_account.reload.bill_counterparties).to be_empty
        end

        it 'creates an error log' do
          subject.migrate!
          expect(ErrorLog.last).to have_attributes(
            source: bcp_2,
            message: 'Could not migrate bill counterparty.',
            location: "#{described_class.name}#migrate!"
          )
        end
      end
    end
  end
end
