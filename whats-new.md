версия: 13.2-mad.12
пуш ru: что нового в mad: код паники, режим стримера, перенос сессий, свои жесты, «сейчас слушает» в профиле и ещё куча всего
пуш en: what's new in mad: panic code, streamer mode, session transfer, custom gestures, «now listening» in profiles and a lot more

все изменения с релиза 2.0.3 (19 ноября). в админке b.mad.tg ▸ «Что нового» блок ru вставляется в «Текст, ru», блок en в «Текст, en»

===== ru =====

# что нового в mad

большое обновление с прошлого релиза 👋 ссылки ведут прямо в нужную настройку

## 🎧 сейчас слушает и играет
- [аккаунты площадок](mad://accounts) показывают, что ты слушаешь в ![🎧](5346074681004801565) **spotify** и **last.fm** и во что играешь в ![🎮](5373144051690258848) **steam**: вместо «в сети» в шапке чата и карточкой в профиле
- у трека есть таймлайн с прошедшим временем и длиной, игра показывает, сколько ты в ней сидишь
- включается отдельно в каждой площадке, по умолчанию выключено
- **xbox** в списке площадок, новые площадки и иконки приходят с сервера без обновления клиента
- фавикон своего домена в профиле обновляется по кнопке

## 🔒 защита
- [код паники](mad://panic): если у тебя стоит код-пароль телеграма или пароль mad, можно задать второй, тревожный код. заставили открыть клиент — вводишь его вместо настоящего: mad откроется как обычно и сразу выйдет из аккаунтов, которые ты отметил. переписка останется на сервере, потом войдёшь заново по коду из смс. делай его той же длины и вида, что настоящий, чтобы не заметили
- [режим стримера](mad://streamer): при записи экрана, трансляции и airplay закрытые чаты, список чатов или весь экран в записи чёрные
- [пароль на разделы](mad://password): архив, секретные чаты, звонки, настройки, удаление чатов и удалённые сообщения
- автоблокировка «сразу» и «через 5 секунд»
- [проверка перед отправкой](mad://privacy): клиент переспросит, если в тексте или подписи похоже на ключ, пароль, номер карты или фразу от кошелька
- в шапке мини-приложения виден настоящий адрес сайта

## 🔑 сессии
- [экспорт сессии](mad://settings) в зашифрованный файл .mad под отдельным паролем от 12 символов: так аккаунт переносится на твоё другое устройство без кода входа
- импорт такого файла в mad ▸ сессии или прямо на экране входа, когда добавляешь аккаунт
- файл сессии — это полный доступ к аккаунту, никому его не передавай

## 👤 приватность
- [приватность для одного человека](mad://privacy) прямо из его профиля: в сети, фото, номер, о себе, день рождения, подарки, звонки, пересылки
- «как меня видят»: твой профиль глазами незнакомца, контакта или конкретного человека
- [память о людях](mad://privacy): имена удалённых аккаунтов вместо «удалённый аккаунт», история имён, юзернеймов, аватарок и описаний в профиле: ⋯ → «история»
- [режим призрака](mad://ghost): упоминания снимаются при просмотре, «войти призраком» прямо из меню иконки приложения

## 💬 чаты
- [свои жесты](mad://gestures): двойной тап по своим и чужим сообщениям и свайпы влево и вправо, на выбор ответ, пересылка, перевод, копирование, избранное или меню
- выделить все сообщения автора и скопировать выбранное текстом
- [служебные сообщения](mad://service-messages) прячутся по типам, вступления сворачиваются в одну строку и раскрываются по тапу
- [чужие обои и темы](mad://chats) можно не ставить, жирный и моно видно в превью чатов
- скрыть папку только на этом телефоне: зажми её вкладку
- тап по спойлеру раскрывает только его, а не все сразу

## ✉️ сообщения и медиа
- [переводчик на выбор](mad://translation): телеграм, google или apple прямо на телефоне, плюс запасной
- [расшифровка голосовых](mad://transcription): язык голосовых и чистка «эээ» и «ну»
- голосовые больше не включаются друг за другом сами, в меню скорости плеера есть таймер сна
- вытащить звук из голосового, кружка или видео, сохранить стикер к себе
- текстовые файлы и код открываются прямо в клиенте с подсветкой
- переименовать любой файл перед отправкой, отправить длинный текст одним файлом .txt
- в просмотрщике фото в меню ⋯ есть «копировать»
- у видео внутри длинных сообщений появилось меню ⋯: скорость, качество и сохранение
- [загрузка в dynamic island](mad://messages) показывается только для больших файлов и долгих отправок, и её можно выключить

## 🙈 скрытие
- [лишние кнопки у поля ввода](mad://hiding): скрепка, меню бота, команды, таймер, отложенные, стикеры
- платная мишура: звёздочки премиума, подарки у аватарки, платные реакции, реклама премиума и рейтинг в профиле

## 🔔 уведомления
- [кто-то удалил или изменил сообщение](mad://notifications), тебя удалили из группы или канала
- имя чата под паролем не видно, в скрытых превью пишется тип сообщения
- закрепы из заглушённых и архивных чатов не приходят, можно заглушить одного человека в группах
- локальные уведомления пропадают, когда чат прочитан на другом устройстве

## ⚙️ настройки
- [поиск по настройкам](mad://settings) понимает опечатки, неправильную раскладку, транслит и синонимы, ищет и по описаниям
- «что нового» теперь обновляется без обновления клиента

+++ 🛠 исправления
- спам кнопкой «отправить» больше не шлёт одно сообщение много раз
- экран удалённых сообщений открывается сразу, отправка не подвисает, пока считается архив
- кеш показывает реальный размер видео, а не фантомные гигабайты
- лента чата не сжимается после просмотра видео из длинного сообщения
- клиент не вылетает в фоне, когда прерывается звук, файлы и видео догружаются в фоне
- счётчик непрочитанного больше не залипает на «1», удалённые на другом устройстве темы форума пропадают
- медиа в профиле без чёрных квадратов, снова есть «показать без спойлеров»
- скриншот сообщений: свои сообщения в группах не уезжают от аватарки
- бейджи по нажатию показывают название и описание
- фиксы из открытых pr оригинального телеграма: синхронизация прочитанного, вечное «соединение» после фона, краши на входе и на ссылках, сохранение в фото, кружки с гарнитурой
+++

---
> нашёл баг или есть идея? пиши, всё читаем 🖤
> — [команда mad](https://t.me/yar2slav)

### этот чат
- [ ] без уведомления о новых версиях {silent}
- [ ] больше не показывать этот чат {hide}

===== en =====

# what's new in mad

a big update since the last release 👋 links lead straight to the right setting

## 🎧 now listening and playing
- [platform accounts](mad://accounts) show what you're listening to on ![🎧](5346074681004801565) **spotify** and **last.fm** and what you're playing on ![🎮](5373144051690258848) **steam**: in the chat header instead of «online» and as a card in your profile
- tracks have a timeline with elapsed time and length, games show how long you've been playing
- turned on separately for each platform, off by default
- **xbox** joined the platforms, new platforms and icons arrive from the server without a client update
- your domain's favicon in the profile refreshes with a button

## 🔒 protection
- [panic code](mad://panic): if you have a Telegram passcode or a mad password, you can set a second, emergency code. if someone forces you to open the app, enter it instead of the real one: mad opens as usual and right away logs out of the accounts you checked. your chats stay on the server, and you can sign back in with the SMS code later. make it the same length and kind as the real one so nobody notices
- [streamer mode](mad://streamer): while recording the screen, streaming or using airplay, locked chats, the chat list or the whole screen show up black in the recording
- [a password for sections](mad://password): archive, secret chats, calls, settings, deleting chats and deleted messages
- «immediately» and «in 5 seconds» auto-lock
- [a check before sending](mad://privacy): the app asks again if a text or caption looks like a key, password, card number or wallet phrase
- mini app headers show the real site address

## 🔑 sessions
- [session export](mad://settings) to an encrypted .mad file with a separate password of at least 12 characters: move an account to your other device without a sign-in code
- import that file in mad ▸ sessions or right on the sign-in screen when adding an account
- a session file is full access to the account, never share it

## 👤 privacy
- [privacy for one person](mad://privacy) right from their profile: online status, photo, number, bio, birthday, gifts, calls, forwards
- «how others see me»: your profile as a stranger, a contact or a specific person sees it
- [remembering people](mad://privacy): deleted accounts keep their names, and the history of names, usernames, photos and bios is in the profile: ⋯ → «history»
- [ghost mode](mad://ghost): mentions clear when you view them, «enter as ghost» right from the app icon menu

## 💬 chats
- [custom gestures](mad://gestures): double tap on your own and others' messages and left and right swipes, pick reply, forward, translate, copy, saved messages or the menu
- select all messages from an author and copy the selection as text
- [service messages](mad://service-messages) hide by type, joins collapse into one line and expand on tap
- [others' wallpapers and themes](mad://chats) can be ignored, bold and mono show in chat previews
- hide a folder on this phone only: long-press its tab
- tapping a spoiler reveals only that one, not all of them

## ✉️ messages and media
- [a choice of translator](mad://translation): telegram, google or apple on the phone, plus a backup
- [voice transcription](mad://transcription): voice message language and «uh» and «um» cleanup
- voice messages no longer play one after another by themselves, the player's speed menu has a sleep timer
- extract the audio from a voice message, round video or video, save a sticker to your set
- text files and code open right in the app with highlighting
- rename any file before sending, send a long text as one .txt file
- the photo viewer's ⋯ menu has «copy»
- videos inside long messages got a ⋯ menu: speed, quality and saving
- [uploads in dynamic island](mad://messages) show only for large files and long sends, and can be turned off

## 🙈 hiding
- [extra buttons by the input field](mad://hiding): attach, bot menu, commands, timer, scheduled, stickers
- paid clutter: premium stars, gifts by the avatar, paid reactions, premium ads and the profile rating

## 🔔 notifications
- [someone deleted or edited a message](mad://notifications), you were removed from a group or channel
- the name of a password-locked chat stays hidden, hidden previews show the message type
- pins from muted and archived chats don't come through, you can mute one person in groups
- local notifications disappear when the chat is read on another device

## ⚙️ settings
- [settings search](mad://settings) handles typos, the wrong keyboard layout, transliteration and synonyms, and searches descriptions too
- «what's new» now updates without a client update

+++ 🛠 fixes
- spamming «send» no longer sends one message many times
- the deleted messages screen opens right away, sending doesn't hang while the archive is counted
- storage usage shows the real size of videos, not phantom gigabytes
- the chat no longer shrinks after watching a video from a long message
- the app no longer crashes in the background when audio is interrupted, files and videos keep uploading in the background
- the unread counter no longer sticks at «1», forum topics deleted on another device disappear
- profile media without black squares, «show without spoilers» is back
- message screenshots: your own messages in groups stay next to the avatar
- badges show their name and description on tap
- fixes from open pull requests to the original telegram: read sync, endless «connecting» after the background, crashes at sign-in and on links, saving to photos, round videos with a headset
+++

---
> found a bug or have an idea? write us, we read everything 🖤
> — [the mad team](https://t.me/yar2slav)

### this chat
- [ ] no notification about new versions {silent}
- [ ] never show this chat again {hide}
