require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Users do
  let(:admin) { create(:admin) }
  let!(:bob) { create :user, pfm_user: create(:pfm_user, first_name: 'Bob') }
  let!(:carl) do
    create :user,
           pfm_user:
             create(:pfm_user, first_name: 'Carl', last_name: 'Carlovski')
  end
  let!(:dave) do
    create :user, pfm_user: create(:pfm_user, email: 'dave@davids.on')
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    before do
      bob.profile.update!(legal_first_name: 'Robert')
      bob.reload
    end

    context 'without an authenticated user' do
      let(:context) { { current_admin: nil } }

      it 'returns an empty response' do
        expect(subject.resolve).to have_attributes(users: [], page_count: 1)
      end
    end

    context 'with an authenticated user' do
      it 'returns all users without filter' do
        expect(subject.resolve).to have_attributes(
          users: a_collection_containing_exactly(bob, carl, dave), page_count: 1
        )
      end

      context 'fuzzy search' do
        it 'finds users that match by PfmUser#first_name' do
          expect(subject.resolve(search: 'Bo').users).to contain_exactly(bob)
        end

        it 'finds users that match by PfmUser#last_name' do
          expect(subject.resolve(search: 'Carlov').users).to contain_exactly(
            carl
          )
        end

        it 'finds users that match by PfmUser#email' do
          expect(subject.resolve(search: 'davids.on').users).to contain_exactly(
            dave
          )
        end

        it 'finds users that match by User#profile\'s legal_first_name' do
          expect(subject.resolve(search: 'Robert').users).to contain_exactly(
            bob
          )
        end
      end
    end
  end
end
