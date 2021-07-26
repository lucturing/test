require 'rails_helper'

RSpec.describe FboMigration::Migrators::Funding do
  let_it_be(:user) { create :user, :with_partner }
  let_it_be(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end
  let_it_be(:fbo_account) { create :account, :fbo, owners: [user] }
  let_it_be(:miser_goal) do
    create(:goal, creator: user, account: miser_account, migrated_to: fbo_goal)
  end
  let_it_be(:fbo_goal) { create(:goal, creator: user, account: fbo_account) }
  let_it_be(:active_counterparty) do
    create :counterparty, creator: user, bank_client: :miser
  end
  let_it_be(:partner_counterparty) do
    create :counterparty, creator: user.partner, bank_client: :miser
  end
  let_it_be(:inactive_counterparty) do
    create :counterparty,
           creator: user,
           deleted_at: Time.current,
           bank_client: :miser
  end

  subject { described_class.new(user: user, from_account: miser_account) }

  describe '#migrate!', :include_vault_client do
    it 'moves the users active counterparties' do
      expect { subject.migrate! }.to change {
          active_counterparty.external_keys.fbo.length
        }
        .from(0)
        .to(1)
    end
  end
end
