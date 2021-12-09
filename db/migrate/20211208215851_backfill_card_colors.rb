class BackfillCardColors < ActiveRecord::Migration[6.1]
  def change
    Card.physical.update_all(color: Card::PHYSICAL_COLORS[:primary], secondary_color: Card::PHYSICAL_COLORS[:secondary])

    Card::VIRTUAL_COLORS.map do |set|
      Card.where(color: set[:primary]).update_all(secondary_color: set[:secondary])
    end
  end
end
