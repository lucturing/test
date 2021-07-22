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
      expect { expect(subject.migrate!).to be true }
    end

    it 'is true' do
      expect { expect(subject.migrate!).to be true }
    end
  end
end
