require 'rails_helper'

RSpec.describe FboMigration::Migrators::Subaccounts do
  # let!(:user) do
  #   create :user,
  #          :with_partner,
  #          :with_account,
  #          team_name: 'Awesome sauce',
  #          account_bank_client: Vault::Client::TP_MISER_KEY
  # end
  # let(:miser) { user.accounts.miser.first }
  # let(:fbo) { create(:account, owners: [user]) }
  # let(:subject) { described_class.new(from_account: miser) }
  # before { miser.update!(migrated_to: fbo) }
  # describe '#subaccounts' do
  #   let(:subaccounts) { subject.send(:subaccounts) }
  #   it 'returns nothing if the account has no goals' do
  #     expect(subaccounts).to be_empty
  #   end
  #   it 'returns active goals if present' do
  #     goal = create(:goal, account: miser, creator: user)
  #     expect(subaccounts.to_a).to eq [goal]
  #   end
  #   it 'doesnt return inactive goals' do
  #     goal =
  #       create(:goal, account: miser, creator: user, archived_at: Time.current)
  #     expect(subaccounts).to be_empty
  #   end
  # end
  # describe '#process' do
  #   context 'no subaccounts' do
  #     it 'returns true if there are no goals' do
  #       expect(subject.process).to eq true
  #       expect(fbo.subaccounts.count).to eq 0
  #     end
  #   end
  #   context 'with subaccounts' do
  #     let!(:goal) { create(:goal, account: miser, creator: user) }
  #     before { miser.reload }
  #     it 'migrates the goal to the new account' do
  #       expect(miser.subaccounts.active.to_a).to eq [goal]
  #       expect(fbo.subaccounts.active.to_a).to eq []
  #       subject.process
  #       expect(miser.reload.subaccounts.active.to_a).to eq [goal]
  #       expect(fbo.reload.subaccounts.active.count).to eq 1
  #     end
  #   end
  #   context 'new goal cannot be saved' do
  #     let!(:goals) { create_list(:goal, 3, account: miser, creator: user) }
  #     before { allow_any_instance_of(Goal).to receive(:save).and_return(false) }
  #     it 'does not migrate any subaccounts' do
  #       expect { subject.process }.to_not(
  #         change { fbo.reload.subaccounts.count }
  #       )
  #       expect(goals.pluck(:archived_at)).to eq [nil, nil, nil]
  #     end
  #     it 'creates an error log' do
  #       subject.process
  #       expect(ErrorLog.last).to have_attributes(
  #         source: goals.first,
  #         message: 'Could not save duplicate of Goal',
  #         location: "#{described_class.name}#process"
  #       )
  #     end
  #   end
  # end
end
