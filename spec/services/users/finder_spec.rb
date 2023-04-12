require 'rails_helper'

RSpec.describe Users::Finder do
  let(:admin) { create(:admin) }
  let!(:bob) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Bob',
               last_name: 'Bobberson',
               email: 'bobs@email.com'
             )
  end
  let!(:bob2) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Bob',
               last_name: 'Richardson',
               email: 'bob2@email.com'
             )
  end
  let!(:carl) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Carl',
               last_name: 'Carlovski',
               email: 'carl@aol.com'
             )
  end
  let!(:dave) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Dave',
               last_name: 'Davison',
               email: 'dave@davids.on'
             )
  end

  describe '#search' do
    context 'when searching by user' do
      it 'returns all uesrs with the first name bob' do
        expect(described_class.new(search_criteria: 'bob').search).to eq(
          [bob, bob2]
        )
      end

      it 'returns users based on their preferred name' do
        penellope =
          create :user,
                 pfm_user:
                   create(:pfm_user, first_name: 'Poppy', last_name: 'Parker')
        penellope.profile.update(legal_first_name: 'Penellope')
        penellope.reload
        expect(described_class.new(search_criteria: 'poppy').search).to eq(
          [penellope]
        )
      end

      it 'returns the correct users' do
        expect(described_class.new(search_criteria: 'Carl').search).to eq(
          [carl]
        )
        expect(described_class.new(search_criteria: 'Dave').search).to eq(
          [dave]
        )
        expect(described_class.new(search_criteria: 'Bobberson').search).to eq(
          [bob]
        )
        expect(
          described_class.new(search_criteria: 'Bob Richardson').search
        ).to eq([bob2])
      end

      it 'returns users that partially match' do
        expect(described_class.new(search_criteria: 'da').search).to eq([dave])
      end

      it 'returns an empty array when no users are found' do
        expect(described_class.new(search_criteria: 'Bob Carl').search).to eq(
          []
        )
      end
    end

    context 'when searching by email' do
      it 'returns the correct users' do
        expect(
          described_class.new(search_criteria: 'carl@aol.com').search
        ).to eq([carl])
      end

      it 'returns an empty array when no users are found' do
        expect(
          described_class.new(search_criteria: 'john@jol.com').search
        ).to eq([])
      end
    end

    context 'when searching by id' do
      it 'returns the correct users' do
        expect(described_class.new(search_criteria: bob.id.to_s).search).to eq(
          [bob]
        )
      end

      it 'returns an empty array when no users are found' do
        expect(described_class.new(search_criteria: 100.to_s).search).to eq([])
      end
    end

    context 'when searching by open or close' do
      let!(:account) { create(:account, status: 'open') }
      let!(:user_with_account) { account.users.first }

      let!(:account2) { create(:account, status: 'closed') }
      let!(:user_with_closed_account) { account2.users.first }

      it 'returns the correct users' do
        expect(described_class.new(search_criteria: 'open').search).to include(
          user_with_account
        )

        expect(
          described_class.new(search_criteria: 'closed').search
        ).to include(user_with_closed_account)
      end
    end

    context 'when searching by tp account id' do
      let!(:account) { create(:account, tp_id: 'acct_123') }
      let!(:user_with_account) { account.users.first }

      it 'returns the correct users' do
        expect(
          described_class.new(search_criteria: account.tp_id).search
        ).to include(user_with_account)
      end

      it 'returns an empty array when no users are found' do
        expect(described_class.new(search_criteria: 'acct_456').search).to eq(
          []
        )
      end
    end

    context 'when searching by person id' do
      let(:account) { create(:account) }
      let!(:spiderman) { create(:user, pfm_user: create(:pfm_user)) }
      let!(:ownership) do
        create(
          :account_ownership,
          account: account,
          user: spiderman,
          tp_owner_id: 'psn_1337'
        )
      end

      it 'returns the correct users' do
        expect(
          described_class.new(search_criteria: 'psn_1337').search
        ).to include(spiderman)
      end

      it 'returns an empty array when no users are found' do
        expect(described_class.new(search_criteria: 'person_456').search).to eq(
          []
        )
      end
    end

    context 'when searching by account application id' do
      let!(:spiderman) { create(:user, pfm_user: create(:pfm_user)) }
      let!(:pa) do
        create :person_application,
               user: spiderman,
               awaiting_documentation: false
      end

      let!(:aa) do
        create(:account_application, tp_id: 'aact_123').tap do |obj|
          obj.update(person_applications: [pa])
          obj
        end
      end

      it 'returns the correct users' do
        expect(described_class.new(search_criteria: 'aact_123').search).to eq(
          aa.users
        )
      end

      it 'returns an empty array when no users are found' do
        expect(described_class.new(search_criteria: 'aact_456').search).to eq(
          []
        )
      end
    end
  end
end
