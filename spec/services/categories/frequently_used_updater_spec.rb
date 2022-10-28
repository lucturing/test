require 'rails_helper'

RSpec.describe Categories::FrequentlyUsedUpdater do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:team) { account.team }
  let(:category) { create :category, team: team, name: 'apples', custom: true }

  let(:subject) { described_class.new(team: team) }

  describe '#new' do
    it 'expects a team' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    before { category.update(frequently_used: true) }

    it 'resets frequently used categories' do
      expect { subject.process }.to change { category.reload.frequently_used }
        .from(true)
        .to(false)
    end

    context 'when frequently categorized transactions exist' do
      let(:number2) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:spend][0])
      end
      let(:number3) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:spend][1])
      end
      let(:number4) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:spend][2])
      end
      let(:number5) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:deposit][0])
      end
      let(:number6) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:spend][4])
      end
      let(:number7) do
        team.categories.find_by(name: Category::SOURCE_CATEGORIES[:spend][5])
      end

      let!(:custom_tagged_txes) do
        create_list :tran, 7, category: category, account: account
      end
      let!(:second_tagged_txes) do
        create_list :tran, 6, category: number2, account: account
      end
      let!(:third_tagged_txes) do
        create_list :tran, 5, category: number3, account: account
      end
      let!(:fourth_tagged_txes) do
        create_list :tran, 4, category: number4, account: account
      end
      let!(:fifth_tagged_txes) do
        create_list :tran, 4, category: number5, account: account
      end
      let!(:sixth_tagged_txes) do
        create_list :tran, 3, category: number6, account: account
      end
      let!(:seventh_tagged_txes) do
        create_list :tran,
                    2,
                    category: number7,
                    account: account,
                    display_date: 4.months.ago
      end

      it 'sets frequently used categories as expected' do
        expect { subject.process }.to change {
            [
              category,
              number2,
              number3,
              number4,
              number5,
              number6,
              number7
            ].map { |c| c.reload.frequently_used }
          }
          .from([true, false, false, false, false, false, false])
          .to([true, true, true, true, true, true, false])
      end
    end
  end
end
