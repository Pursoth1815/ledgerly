# 0023 Show tickets from BookMyShow's and District's emails

Status: Accepted (owner, 28 Dec 2026). Adds to ADR 0019.

## Context

On the day of a show, its details should be in Loopd without searching (Phase 12, part 3). BookMyShow and District send each booking by email, to a mailbox Loopd already reads for bank alerts. ADR 0019 allows bank senders only, and one host, `imap.gmail.com`. The owner also wants the movie's picture and the QR code on the ticket.

## Decision

- **Reading.** The personal build also searches for and fetches emails from BookMyShow's and District's domains, in the same check and with the same limits: read-only, only emails that arrive after the mailbox was connected, and only when Loopd checks.
- **The ticket comes from the email's own data.** BookMyShow's emails carry the booking as schema.org `EventReservation` data, and `parseShowEmail` reads that. District's have none, so each detail is read from under its own label (Booking ID, Date & Time, Theatre, Screen, Seats). Nothing is guessed. An email without a confirmed booking is dropped, and its text is never kept.
- **A table of its own.** `core/shows` keeps shows in `shows` (database version 34, with `ticket_url` from 35), one row for each booking ID. A show is not a trip, and its total is never money: the spend comes from the bank's message.
- **Confirmed by the owner.** A show waits in the Review Inbox until it is saved or deleted.
- **One ticket for both apps.** The app sets only the ticket's colours and what Open app opens. The picture shows when there is one; without it the movie's name takes its place (mockup 29e, option A).
- **The movie's picture.** The personal build downloads it from the app's own picture server (`bmscdn.com` or `cdn.district.in`) over HTTPS, once for each show: no redirects, 4 MB at most, and only a real picture file. The request carries no booking details, only the picture's address. It is kept encrypted with Loopd's other files and tried again at the next check if it fails.
- **An email with no movie picture.** District's have none, and a BookMyShow email may have none. For such a booking, from either app, the personal build reads District's public movies page (`https://www.district.in/movies/`) once and finds the poster by the movie's whole name, on the phone, so the page is never told which movie (owner, 28 Dec 2026). A movie the page doesn't list keeps the no-picture design. BookMyShow's own movie pages refuse apps (error 403), so District's page is the one source for both. `robots.txt` allows the page; District's terms could not be read, because their page needs a browser.
- **The QR code** is drawn on the phone from the text in the email, with the `qr` package: pure Dart, no network. No link in the email is ever opened. District's email only links to its QR picture, so its ticket shows the booking ID larger until the owner confirms that the QR holds the same text.
- **Open app** opens the booking's own page in the BookMyShow app (owner, 28 Dec 2026). The email's ticket link goes through a tracking address with the real one written inside it, so the parser reads the real one out and the tracking address is never opened. It is kept only when it is `https://in.bookmyshow.com/profile/purchase-history` for this booking ID, in the encrypted database (version 35), and is never logged or shown. Loopd only hands it to the app when Open app is tapped. A booking saved before this, or with no such link, opens the list of bookings. District's link is a code that can't be read without opening it, so Open app opens the District app, or its website.
- **The store build** stays offline and gets none of this.

## Alternatives considered

- **Shows as a third kind of trip.** Trips have a route, a book-by day and reminders; a show has none of these.
- **Keeping the email's QR picture.** It needs another download from an address that names the booking.
- **Posters from another movie site.** It would tell that site which movie the owner watches.
- **District's page for the one movie.** It lists every movie, but asking for it names the movie.

## Consequences

- The guardrail in `CLAUDE.md` and the proposal names both uses of the network.
- The app's picture server sees that this phone asked for a movie's picture, as when the email itself is opened.
- If an app changes its emails, no ticket comes; nothing wrong is saved. If District changes its movies page, no poster is found and the no-picture design stays.
- District's page lists only some movies (18 names on 28 Dec 2026), so some bookings get no poster.

## Not Yet Verified

- A real booking email read on the phone, the picture's download, and the QR code at a cinema.
- iOS: not built.
