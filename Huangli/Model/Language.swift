import Foundation
import Observation

/// The language of the app. It follows the phone until the user chooses one in the settings.
@Observable final class AppLanguage {
    static let shared = AppLanguage()
    var isChinese: Bool { didSet { UserDefaults.standard.set(isChinese, forKey: "isChinese") } }

    private init() {
        isChinese = UserDefaults.standard.object(forKey: "isChinese") as? Bool ?? Locale.preferredLanguages.first?.hasPrefix("zh") ?? false
    }

    /// For dates and lists. The region of the phone still decides their order.
    var locale: Locale {
        let current = Locale.current, code = isChinese ? "zh" : "en"
        return current.language.languageCode?.identifier == code ? current : Locale(identifier: isChinese ? "zh-Hans" : "en_\(current.region?.identifier ?? "MY")")
    }
}

/// ponytail: two languages side by side, so a missing translation cannot compile. Move to a String Catalog
/// if the app gets a third language.
var isChinese: Bool { AppLanguage.shared.isChinese }

func t(_ zh: String, _ en: String) -> String { isChinese ? zh : en }

/// An almanac term in the language of the app. The app never shows two languages at the same time.
func say(_ term: String) -> String { isChinese ? term : Glossary.english[term] ?? term }

/// Some days have no 宜 or no 忌. The page says so.
func orNothing(_ terms: [String]) -> [String] { terms.isEmpty ? [t("无", "Nothing")] : terms }

/// A pair of stem and branch. 丙午 is "Fire Horse" in English.
func sayPillar(_ pair: String) -> String {
    guard !isChinese, let stem = pair.first, let branch = pair.last else { return pair }
    return "\(Element(stem: String(stem)).en) \(sayBranch(String(branch)))"
}
func sayStem(_ stem: String) -> String {
    isChinese ? stem : "\(["甲", "丙", "戊", "庚", "壬"].contains(stem) ? "Yang" : "Yin") \(Element(stem: stem).en)"
}
func sayBranch(_ branch: String) -> String { isChinese ? branch : say(Zodiac.animals[Zodiac.branches.firstIndex(of: branch) ?? 0]) }

func list(_ items: [String]) -> String { items.formatted(.list(type: .and, width: .narrow).locale(AppLanguage.shared.locale)) }

enum Glossary {
    static let english: [String: String] = {
        var all: [String: String] = [:]
        for line in source.split(separator: "\n") {
            for pair in line.split(separator: ";") {
                let parts = pair.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count == 2 { all[parts[0]] = parts[1] }
            }
        }
        return all
    }()

    private static let source = """
    祭祀=Worship;祈福=Pray for blessings;求嗣=Pray for a child;开光=Consecrate a statue;塑绘=Paint or sculpt deities;齐醮=Taoist rite;斋醮=Taoist rite;沐浴=Ritual bath
    酬神=Thank the gods;造庙=Build a temple;祀灶=Worship the Kitchen God;焚香=Burn incense;谢土=Thank the earth god;出火=Move the altar;雕刻=Carve;嫁娶=Marry
    订婚=Get engaged;纳采=Betrothal gifts;问名=Exchange birth charts;纳婿=Groom joins bride's family;归宁=Bride visits parents;安床=Set up a bed;合帐=Hang bed curtains;冠笄=Coming of age;订盟=Make an engagement
    进人口=Welcome a new member;裁衣=Make clothes;挽面=Thread the face;开容=Thread the face;修坟=Repair a grave;启钻=Open a grave;破土=Break ground for a grave;安葬=Bury;立碑=Raise a gravestone
    成服=Put on mourning;除服=End mourning;开生坟=Prepare one's own grave;合寿木=Make a coffin;入殓=Lay in the coffin;移柩=Move the coffin;普渡=Offerings to spirits;入宅=Move into a home;安香=Set up an altar
    安门=Fit a door;修造=Renovate;起基=Lay foundations;动土=Break ground;上梁=Raise the roof beam;竖柱=Raise pillars;开井开池=Dig a well or pond;作陂放水=Build a dam;拆卸=Demolish
    破屋=Pull down a house;坏垣=Pull down a wall;补垣=Repair a wall;伐木做梁=Cut timber for beams;作灶=Build a stove;解除=Clear bad luck;开柱眼=Cut pillar joints;穿屏扇架=Fit frames;盖屋合脊=Finish a roof
    开厕=Build a toilet;造仓=Build a store;塞穴=Block holes;平治道涂=Repair a road;造桥=Build a bridge;作厕=Build a toilet;筑堤=Build a dyke;开池=Dig a pond;伐木=Cut trees;开渠=Dig a channel
    掘井=Dig a well;扫舍=Clean the house;放水=Release water;造屋=Build a house;合脊=Close the roof ridge;造畜稠=Build a pen;修门=Repair a door;定磉=Set pillar bases;作梁=Make beams;修饰垣墙=Decorate walls
    架马=Set up a work frame;开市=Open a business;挂匾=Hang a signboard;纳财=Collect money;求财=Seek wealth;开仓=Open a store;买车=Buy a car;置产=Buy property;雇佣=Hire people;出货财=Send out goods
    安机械=Install machines;造车器=Build a vehicle;经络=Weave;酝酿=Brew;作染=Dye cloth;鼓铸=Cast metal;造船=Build a boat;割蜜=Collect honey;栽种=Plant;取渔=Fish;结网=Make nets;牧养=Raise livestock
    安碓磑=Set up a mill;习艺=Learn a craft;入学=Start school;理发=Cut hair;探病=Visit the sick;见贵=Meet an important person;乘船=Travel by boat;渡水=Cross water;针灸=Acupuncture;出行=Travel
    移徙=Move house;分居=Set up a separate home;剃头=Shave the head;整手足甲=Trim nails;纳畜=Buy livestock;捕捉=Pest control;畋猎=Hunt;教牛马=Train animals;会亲友=Meet family and friends;赴任=Start a new post
    求医=See a doctor;治病=Treat an illness;词讼=Go to court;起基动土=Start construction;破屋坏垣=Demolish;盖屋=Roof a house;造仓库=Build a store;立券交易=Sign and trade;交易=Trade;立券=Sign a contract
    安机=Install machines;会友=Meet friends;求医疗病=See a doctor;诸事不宜=Avoid everything;馀事勿取=Avoid all else;行丧=Hold a funeral;断蚁=Remove termites;归岫=Return a coffin home
    立春=Start of Spring;雨水=Rain Water;惊蛰=Insects Awaken;春分=Spring Equinox;清明=Clear and Bright;谷雨=Grain Rain;立夏=Start of Summer;小满=Grain Buds;芒种=Grain in Ear;夏至=Summer Solstice;小暑=Minor Heat;大暑=Major Heat
    立秋=Start of Autumn;处暑=End of Heat;白露=White Dew;秋分=Autumn Equinox;寒露=Cold Dew;霜降=Frost Descends;立冬=Start of Winter;小雪=Minor Snow;大雪=Major Snow;冬至=Winter Solstice;小寒=Minor Cold;大寒=Major Cold
    春节=Chinese New Year;元宵节=Lantern Festival;龙头节=Dragon Raises Its Head;端午节=Dragon Boat Festival;七夕节=Qixi Festival;中元节=Hungry Ghost Festival;中秋节=Mid-Autumn Festival;重阳节=Double Ninth;腊八节=Laba Festival;除夕=Lunar New Year's Eve;清明节=Tomb-Sweeping Day
    接神日=Welcome the gods back;隔开日=Break of the holiday;迎财神=Welcome the God of Wealth;人日=Everyone's birthday;谷日=Birthday of Grain;顺星节=Star Festival;天日=Birthday of Heaven;天公诞=Jade Emperor's birthday;地日=Birthday of Earth;天穿节=Sky Mending Day
    填仓节=Granary Day;正月晦=Last of the first month;中和节=Zhonghe Festival;社日节=Earth God Day;上巳节=Shangsi Festival;分龙节=Dragons Part;会龙节=Dragons Meet;天贶节=Heaven's Gift Day;观莲节=Lotus Day;五谷母节=Mother of Grain Day
    财神节=God of Wealth Day;地藏节=Ksitigarbha Day;天灸日=Heavenly Moxa Day;寒衣节=Winter Clothes Day;十成节=Tenth of the Tenth;下元节=Water Official's Day;驱傩日=Exorcism Day;尾牙=Year-end feast;祭灶日=Kitchen God Day;寒食节=Cold Food Festival;春社=Spring Earth God Day;秋社=Autumn Earth God Day
    观音诞=Guanyin's birthday;妈祖诞=Mazu's birthday;浴佛节=Buddha's birthday;观音成道=Guanyin's enlightenment;关帝诞=Guan Yu's birthday;九皇爷诞=Nine Emperor Gods;观音出家=Guanyin's renunciation
    鼠=Rat;牛=Ox;虎=Tiger;兔=Rabbit;龙=Dragon;蛇=Snake;马=Horse;羊=Goat;猴=Monkey;鸡=Rooster;狗=Dog;猪=Pig
    正北=North;东北=Northeast;正东=East;东南=Southeast;正南=South;西南=Southwest;正西=West;西北=Northwest;中宫=Centre;东=East;南=South;西=West;北=North
    建=Establish;除=Remove;满=Full;平=Balance;定=Settle;执=Hold;破=Break;危=Danger;成=Succeed;收=Receive;开=Open;闭=Close
    青龙=Azure Dragon;明堂=Bright Hall;天刑=Heavenly Penalty;朱雀=Vermilion Bird;金匮=Golden Chest;天德=Heavenly Virtue;白虎=White Tiger;玉堂=Jade Hall;天牢=Heavenly Prison;玄武=Black Tortoise;司命=Lord of Fate;勾陈=Hooked Array
    海中金=Metal in the Sea;沙中金=Metal in Sand;炉中火=Furnace Fire;山下火=Fire below the Hill;大林木=Great Forest Wood;平地木=Wood of the Plain;路旁土=Roadside Earth;壁上土=Earth on the Wall;剑锋金=Sword-Edge Metal;金箔金=Gold Leaf Metal
    山头火=Hilltop Fire;覆灯火=Lamp Fire;涧下水=Ravine Water;天河水=Milky Way Water;城头土=City Wall Earth;大驿土=Post Road Earth;白蜡金=White Wax Metal;钗钏金=Hairpin Metal;杨柳木=Willow Wood;桑柘木=Mulberry Wood
    泉中水=Spring Water;大溪水=Great Stream Water;屋上土=Rooftop Earth;沙中土=Earth in Sand;霹雳火=Thunderbolt Fire;天上火=Fire in the Sky;松柏木=Pine Wood;石榴木=Pomegranate Wood;长流水=Long River Water;大海水=Ocean Water
    蚯蚓结=Earthworms coil;麋角解=Elk shed their antlers;水泉动=Springs stir;雁北乡=Geese turn north;鹊始巢=Magpies build nests;雉始雊=Pheasants call;鸡始乳=Hens brood;征鸟厉疾=Hawks fly fast;水泽腹坚=Lakes freeze to the middle
    东风解冻=East wind melts the ice;蛰虫始振=Sleeping insects stir;鱼陟负冰=Fish rise to the ice;獭祭鱼=Otters lay out fish;候雁北=Geese fly north;草木萌动=Plants sprout;桃始华=Peach trees flower;仓庚鸣=Orioles sing;鹰化为鸠=Hawks give way to cuckoos
    玄鸟至=Swallows arrive;雷乃发声=Thunder sounds;始电=First lightning;桐始华=Paulownia flowers;田鼠化为鴽=Voles give way to quails;虹始见=First rainbow;萍始生=Duckweed grows;鸣鸠拂其羽=Cuckoos shake their wings;戴胜降于桑=Hoopoes land in mulberry trees
    蝼蝈鸣=Mole crickets sing;蚯蚓出=Earthworms come out;王瓜生=Snake gourds grow;苦菜秀=Sow thistle flowers;靡草死=Soft grasses die;麦秋至=Wheat ripens;螳螂生=Mantises hatch;鵙始鸣=Shrikes call;反舌无声=Mockingbirds fall silent
    鹿角解=Deer shed their antlers;蜩始鸣=Cicadas sing;半夏生=Pinellia grows;温风至=Warm winds come;蟋蟀居壁=Crickets move to the walls;鹰始挚=Young hawks learn to hunt;腐草为萤=Fireflies rise from old grass;土润溽暑=Damp soil and heat;大雨行时=Heavy rains
    凉风至=Cool winds come;白露降=White dew falls;寒蝉鸣=Autumn cicadas sing;鹰乃祭鸟=Hawks lay out birds;天地始肃=The world turns solemn;禾乃登=Grain ripens;鸿雁来=Wild geese come;玄鸟归=Swallows leave;群鸟养羞=Birds store food
    雷始收声=Thunder stops;蛰虫坯户=Insects seal their burrows;水始涸=Water dries up;鸿雁来宾=The last geese arrive;雀入大水为蛤=Sparrows give way to clams;菊有黄花=Chrysanthemums flower;豺乃祭兽=Jackals lay out prey;草木黄落=Leaves turn and fall;蛰虫咸俯=Insects go to ground
    水始冰=Water freezes;地始冻=Ground freezes;雉入大水为蜃=Pheasants give way to clams;虹藏不见=Rainbows hide;天气上升地气下降=Sky and earth draw apart;闭塞而成冬=All closes for winter;鹖鴠不鸣=Night birds fall silent;虎始交=Tigers mate;荔挺出=Irises sprout
    比肩=Peer;劫财=Rival;食神=Ease;伤官=Edge;偏财=Windfall;正财=Income;七杀=Pressure;正官=Order;偏印=Insight;正印=Support;日主=Day Master
    甲不开仓财物耗散=Do not open the store: goods run out;乙不栽植千株不长=Do not plant: nothing grows;丙不修灶必见灾殃=Do not repair the stove: trouble follows;丁不剃头头必生疮=Do not shave the head: sores follow;戊不受田田主不祥=Do not take on land: bad for the owner
    己不破券二比并亡=Do not break a contract: both sides lose;庚不经络织机虚张=Do not weave: the loom runs empty;辛不合酱主人不尝=Do not make sauce: the host will not taste it;壬不泱水更难提防=Do not divert water: floods are hard to stop;癸不词讼理弱敌强=Do not go to court: the other side is stronger
    子不问卜自惹祸殃=Do not tell fortunes: it invites trouble;丑不冠带主不还乡=Do not hold a coming of age: you may not return home;寅不祭祀神鬼不尝=Do not worship: the gods will not taste it;卯不穿井水泉不香=Do not dig a well: the water is not sweet
    辰不哭泣必主重丧=Do not weep: more mourning follows;巳不远行财物伏藏=Do not travel far: money hides;午不苫盖屋主更张=Do not roof a house: the owner changes;未不服药毒气入肠=Do not take tonics: they turn to poison;申不安床鬼祟入房=Do not set up a bed: spirits enter the room
    酉不会客醉坐颠狂=Do not host guests: they get drunk and wild;戌不吃犬作怪上床=Do not eat dog: strange things follow;亥不嫁娶不利新郎=Do not marry: bad for the groom
    """
}
