require 'rails_helper'

RSpec.describe Pods::Assigner do
  let(:account) { create(:account, :without_pod) }
  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'expects an account to handle assignment on' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(account: account) }.to_not raise_error
    end
  end

  describe '#process' do
    context 'a new account with both new owners' do
      it 'generates a new pod and assigns' do
        expect { subject.process }.to change(Pod, :count).by(1)
        expect(account.pod).to_not eq nil
      end
    end

    context 'a new account with 1 new owner' do
      let(:existing_account) { create(:account) }
      let!(:mutual_owner) do
        u = account.users.first
        u.account_ownerships.create(account: existing_account, role: 'owner')
        u
      end

      it 'generates a new pod and assigns' do
        expect { subject.process }.to change(Pod, :count).by(1)
        expect(account.pod).to_not eq nil
      end
    end

    context 'a new account with no new owners' do
      let(:existing_account) { create(:account) }

      before do
        account.account_ownerships.destroy_all
        existing_account.owners.map do |owner|
          owner.account_ownerships.create(account: account, role: 'owner')
        end
      end

      it 'assigns the account to the existing pod' do
        expect { subject.process }.to_not change(Pod, :count)
        expect(account.pod).to eq existing_account.pod
      end
    end

    context 'a new account where an existing pod has both owners + another owner' do
      let!(:existing_account) { create(:account) }
      let!(:sibling_account) { create(:account) }

      before do
        sibling_account.account_ownerships.destroy_all
        account.owners.map do |owner|
          owner.account_ownerships.create(
            account: existing_account,
            role: 'owner'
          )
          owner.account_ownerships.create(
            account: sibling_account,
            role: 'owner'
          )
        end

        expect(existing_account.owners.length).to eq 4
        expect(existing_account.pod.account_owners.map(&:id)).to match_array(
          existing_account.users.map(&:id)
        )
      end

      it 'assigns to the existing pod of full ownership matching' do
        expect { subject.process }.to_not change(Pod, :count)
        expect(account.pod_id).to eq sibling_account.pod_id
      end
    end
  end
end
