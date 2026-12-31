# Company origins, patrons and the Sudanese contract economy

**Status:** Design direction captured from discussion with Samuel, 30 December 2026. This is a working design brief, not a complete historical or mechanical specification. Specific bonuses, starting resources, event chains and patron availability remain to be designed.

## 1. Core direction: the player creates the company

The game is moving away from identifying one fixed unit or formation as the heroes. The player creates and develops their own mercenary company.

Company creation should establish more than a name and appearance. A company's origin should give it:
- A plausible history and reason for existing.
- A distinctive initial pool of people and skills.
- Starting equipment, contacts and resources.
- Opportunities and limitations that influence early play.
- Economic and social vulnerabilities that can develop into campaign events.

These origins are not rigid classes. A company can change, recruit beyond its original circle and develop capabilities that were not part of its beginnings.

The House of Douglas is part of the setting and its industrial, commercial and political world; it is not automatically the identity, badge or chain of command of every player company. Keep player-company identity separate from House identity.

## 2. Example company origin: Southwestern oilfield guards

One proposed origin is a group of Southwesterners, particularly men from Texas and Louisiana, who worked protecting wildcat oil prospectors, drilling crews, camps, equipment and supply movements.

A substantial portion of the group could be former American Civil War soldiers from both Union and Confederate sides. These are men whose lives did not settle into a stable peacetime pattern after the war. They drifted through frontier security, cattle work, prospecting, transport, railroad or industrial work, and eventually found employment together.

This is not a claim that all members share the same politics or that every veteran is psychologically damaged. Their shared experience is a varied mix of military service, hard civilian work, mobility and an occupational culture built around isolated jobs.

Possible personnel backgrounds include:
- Former Union and Confederate veterans, including former officers and NCOs.
- Guards, scouts, hunters and teamsters.
- Mechanics, drill hands and other oilfield workers.
- Men experienced in camp security, convoy escort and frontier logistics.

Possible gameplay expression (ideas, not approved numerical modifiers):
- Familiarity with defending isolated camps and equipment.
- Practical field repairs and machinery handling.
- Experience escorting supply movements.
- Strong small-team independence and frontier fieldcraft.
- Less formal military cohesion at the outset, depending on the company's actual personnel.

### Economic vulnerability

**Decided by Samuel, 30 December 2026:** the backers are mineral speculators in general. "They WANT oil but will take any profit to be found." A dry well is a setback, but another paying mineral find can keep them interested. Their funding depends on the commercial venture, not on an enduring political or personal attachment to the company.

If successive wells fail to produce commercially viable oil and nothing else worth selling turns up, drilling costs mount, equipment is lost, or investors lose confidence, the money can simply stop. The patron need not become an enemy or blame the company: the underlying business has failed.

This creates a distinct starting pressure. The company may need to diversify into ordinary contracts, secure another investor, preserve cash or become independent before its initial funding runs out.

The American gun makers are not backers of this origin. They are providers: see section 5. This replaces the earlier draft (`docs/design/american-company.md` on branch `claude/godot-units-turns`), which had them paying for the company from the start.

## 3. Example patron: grandson of a dispossessed French aristocrat

**Direction from Samuel, 30 December 2026:** the patron is a descendant of the dispossessed noble, "perhaps his grandson". The noble himself belongs to the 1790s, about 90 years before the 1885 campaign.

**The grandfather.** A French aristocrat with family wealth and property in Paris, born around 1760, who was away visiting or managing family interests in Saint-Domingue when events in France and the Caribbean transformed his position. The family lost its French estates, property, accounts and investments, and then its property in the colony.

**The grandson, the patron.** Born around 1830 to 1850, so about 35 to 55 in 1885. He inherits the title, the family story and what money was saved or recovered. He has substantial wealth, but not the family's former French financial and property base.

This distinction is important:
- His title, family identity and some personal connections may survive, but do not automatically restore the family's former influence.
- His money may be difficult to transfer or deploy through European institutions, creating a difference between wealth and practical liquidity.

**Where the family lives: rolled at random.** Samuel, 30 December 2026: "I would make it a roll for random old french posessions with some kind of benefit for each?" Each new campaign that starts with this patron rolls one place, and the place gives a benefit.

The places and benefits below are **Claude's proposals, not approved**, and have no numbers yet. "Old French possessions" is read here as any place France had held, whether or not it was still French in 1885.

| Place | In 1885 | Proposed benefit | Does the family fit? |
|---|---|---|---|
| Louisiana | United States, sold by France in 1803 | A better first contract, through the mineral speculators | Yes. Many Saint-Domingue refugees settled in New Orleans. |
| Martinique | French | More starting money | Yes. Old French planter families were still there. |
| Mauritius | British, taken from France in 1810 | Cheaper supplies by sea | Yes. The French settlers stayed on and ran the sugar industry. |
| Pondicherry, India | French | Recruits cost less | Yes, as cloth merchants or officials rather than planters. |
| Saint-Louis, Senegal | French | His first men are used to desert heat (stamina) | Yes, as a trading family tied to Bordeaux rather than planters. |
| Quebec | Canada, under Britain since 1760 | Scouts cost less to hire | Weakest. France lost it before the Revolution, and most nobles who fled to Canada soon left. It needs a rare family that stayed. |

Care needed: Pondicherry was a port for shipping indentured laborers overseas, so "recruits cost less" must clearly mean paid volunteers, not cheap or bound labor.

### Historical check
- Haiti's 1805 constitution barred white men of any nation from owning property there, and confiscated property that had belonged to white Frenchmen ([text, articles 12 and 13 and general disposition 12](https://www.college.columbia.edu/sites/default/files/1805%20Haitian%20Constitution.pdf)). The wording changed in later constitutions.
- The bar on foreigners owning land still held in the campaign's own year. Haiti's secretary of state wrote on 26 October 1885 that nobody but a Haitian could own estates there "under any title whatsoever" ([US diplomatic papers, 1885](https://history.state.gov/historicaldocuments/frus1885/d384)). The [1918 constitution](https://history.state.gov/historicaldocuments/frus1918/d478a) gave foreign residents that right.
- France made Haiti pay for its independence from 1825. Some 8,000 former colonists, or their heirs and assignees, were compensated, at first set at a tenth of the 1789 value of their property and later cut ([French national library](https://heritage.bnf.fr/france-ameriques/en/haiti-independence-debt-article)). This money came from Haitians, many of them freed from slavery or their descendants, and the game should not present it as a harmless inheritance.
- A French law of 27 April 1825 separately compensated owners whose property in France had been confiscated ([University of Toulouse Capitole](https://publications.ut-capitole.fr/id/eprint/32844/1/Article%20colloque%20AFHIP%20Biens%20des%20%C3%A9migr%C3%A9s.pdf)). Both payments could have reached this family.
- More than 10,000 refugees from Saint-Domingue had reached New Orleans by early 1810: roughly a third white, a third free people of African descent and a third enslaved ([64 Parishes](https://64parishes.org/refugee-revolution)).
- After Britain took Mauritius in 1810 the French settlers were allowed to stay, and they held the sugar industry through the 19th century ([Franco-Mauritians](https://en.wikipedia.org/wiki/Franco-Mauritians)).
- About forty nobles founded a royalist colony in Ontario, not Quebec, in 1798; most went home within a few years ([French national library](https://heritage.bnf.fr/france-ameriques/en/node/4967)).
- Pondicherry traded blue cloth to Senegal by way of Marseille and Bordeaux. Over 130,000 indentured laborers were recruited in India for overseas plantations between 1848 and 1885 ([French national library](https://heritage.bnf.fr/france-southasia/en/trading-posts-india-article)).
- Saint-Louis business was led by Bordeaux trading houses and by families of mixed French and African descent ([study of the Bank of Senegal](https://www.cambridge.org/core/product/4C2D7083834EA3912C627313B6736F05/core-reader)).
- Martinique's white landed families descend from the first colonists ([encyclopedia entry](https://www.encyclopedia.com/humanities/encyclopedias-almanacs-transcripts-and-maps/martinique-and-guadeloupe)). That they still held land in 1885 is general knowledge, not checked in a source.

He may have commercial, family or intermediary contacts in Algiers and French North Africa, as well as Marseille, the Mediterranean and Caribbean. These contacts should be treated as networks of people and institutions, not as automatic command over local affairs.

Possible patron contributions include capital, introductions, access to merchants and shipping, European expatriate contacts, and unusual commercial opportunities. Possible complications include disputed claims, political enemies, financial transfer difficulties and obligations to former associates.

Historical framing needs care: Saint-Domingue's revolution and Haiti's independence were not simply an extension of the French Revolution. If this patron is developed into a named character, establish his and his grandfather's dates, property interests, relationship to plantation slavery and the Haitian Revolution, and the actual institutions holding his money. Do not romanticize the loss of plantation wealth or erase the people whose emancipation transformed the colony.

## 4. International interests in the Sudanese theatre

The Sudan campaign should acknowledge that multiple outside powers and commercial networks have interests in the region. Some may seek influence indirectly, using merchants, companies, intermediaries and mercenary organizations. This can create a proxy-conflict dimension without making Sudan merely a battlefield for Europeans.

Potential outside interests already discussed:
- Belgian interests.
- German interests.
- French interests.
- Italian interests.
- Japanese interests.
- Ottoman interests.

Additional important regional and external actors to consider:
- **Egyptian interests:** The Khedivate's claims, administrative history, Nile interests and the question of Sudan's political future.
- **Ethiopian interests:** An independent regional power with direct frontier and security concerns.
- **Russian interests:** A more peripheral or opportunistic possibility, including interest in Ethiopia and the Red Sea.
- **Zanzibar and wider Indian Ocean commercial networks:** Particularly relevant to trade and shipping beyond the immediate Sudan theatre.
- **Indian commercial and military connections:** Important to the wider British imperial and Red Sea logistics picture, without treating British India as an independent foreign patron.
- **Red Sea and Sudanese commercial communities:** Greek, Egyptian, Arabian/Hadhrami, Beja and other merchant and intermediary networks.

These are a pool of actors and possible relationships, not a requirement that every group become a playable patron. Historical presence, influence and degree of involvement must be researched separately for the chosen campaign date and location.

The Ottoman Empire is specifically included as an interested power. One possible Ottoman-linked patron's aim is to maintain stability and peace, protect commerce and prevent the conflict from spreading or destabilizing neighbouring interests. This is a character or patron concept, not a claim that the Ottoman state could directly control events in Sudan.

## 5. Four different kinds of relationship

Do not make every interested power a patron. The system should distinguish:

### Patrons
People, institutions or organizations with an ongoing relationship with the company. A patron may provide initial capital, equipment, introductions, political protection, recruitment contacts or access to work. Patronage is a continuing relationship with expectations and risks.

### Contract issuers
Organizations or individuals who commission a particular job without necessarily sponsoring the company. Examples could include an Egyptian authority, an Italian commercial concern, a British shipping company, an Ottoman administrator, a Greek merchant or a local Sudanese authority.

Contracts should be much more numerous than patrons. A company may have one principal patron, perhaps a few secondary financial relationships, and many independent contracts over its career.

### Interested parties
Actors whose ambitions or actions affect the campaign even if they never hire the company. They may compete with a patron, obstruct a contract, provide intelligence, impose restrictions, become hostile or offer opportunities.

### Providers
**Direction from Samuel, 30 December 2026,** on the American gun makers: "they are added as assets, research, and material providers." Read here as firms that supply equipment, research and materials. They are not patrons and do not fund the company.

Proposals by Claude, not approved:
- **Equipment:** a provider's weapons and parts become available to buy, and connect to the weapon upgrades bought in camp.
- **Research:** working with a provider opens its line of research.
- **Materials:** a provider sells metals and parts for the Foundry, the planned system for mixing and testing alloys.
- A company can deal with several providers at once, whatever its origin or patron.

Using real makers' names needs a legal check before release.

A power can move between these roles over time, but the roles should not be conflated.

## 6. Patronage can end for different reasons

Losing a patron should be a major campaign event, not an automatic game-over condition. It can happen without the patron becoming hostile.

Possible causes include:
- **Political disagreement:** The company acts against the patron's interests; support is withdrawn, access is restricted or the patron becomes actively hostile.
- **Commercial failure:** The patron's venture fails, as with the mineral speculators whose wells and prospects yield nothing they can sell.
- **Bankruptcy or liquidity crisis:** A commercial house cannot meet its commitments.
- **Regime or office change:** The patron loses political position or protection.
- **Death or succession:** The patron dies and the successor declines to continue the relationship.
- **Objective completed:** The original reason for patronage no longer exists.

Possible consequences include loss of funding, equipment access, introductions, supplier credit or contract referrals; demands to settle outstanding obligations; blacklisting; or active interference. Conversely, a rival may offer to take the company on, or the company may survive independently.

A reputable company can still lose a patron. General reputation and the patron's personal or institutional relationship with the company are separate.

## 7. Separate reputation, performance and alignment

The design should keep these concepts distinct:
- **Company reputation:** General perceptions of competence, reliability and success.
- **Patron relationship:** The standing of the company with a particular patron.
- **Contract performance:** Whether a specific obligation was fulfilled.
- **Political alignment:** Whether the company's actions are compatible with a patron's wider interests.
- **Financial health:** Whether the company can meet payroll, maintain equipment and continue operating.

This allows a company to be highly capable but politically unwelcome, or to lose its backer because the backer's own business failed despite excellent company performance.

## 8. Campaign design principle

The player commands an independent mercenary company in a politically complicated theatre. The people who finance or hire it may have ambitions much larger than the immediate job, and those ambitions may conflict.

However, Sudanese and other regional actors must retain agency. Sudanese factions and local authorities should be capable of employing, negotiating with, opposing or competing with mercenary companies. They must not become passive pieces moved solely by European patrons.

The campaign's proxy-war dimension should emerge from intersecting interests, indirect sponsorship, commercial competition and contract choices—not from replacing the historical conflict with a fictional contest in which outside powers are the only meaningful actors.

## 9. Open design work

The following are not yet settled:
- The exact list and availability of company origins.
- The mechanical benefits and drawbacks of each origin.
- Starting company finances, equipment and personnel.
- Whether the player can have multiple patrons or only one principal patron.
- How patron influence, obligations and hostility are represented.
- Which national or commercial actors can issue contracts in each campaign region.
- The exact chronology and historical grounding of each patron and contract issuer.
- How local Sudanese political, commercial and community actors are represented in the contract economy.

Treat examples and possible modifiers in this document as design proposals unless Samuel explicitly confirms them.
