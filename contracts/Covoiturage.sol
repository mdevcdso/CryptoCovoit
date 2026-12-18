// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Covoiturage entre etudiants avec caution anti no-show
contract Covoiturage {
    // --- TYPES ---

    // Etapes d'une reservation :
    // Aucune -> Reservee -> Presente (caution rendue) ou Absente (caution gardee)
    // "Aucune" est en premier car c'est la valeur par defaut dans un mapping.
    enum StatutReservation { Aucune, Reservee, Presente, Absente }

    struct Trajet {
        address conducteur;
        string depart;
        string arrivee;
        uint256 dateDepart;      // timestamp en secondes, comme block.timestamp
        uint256 placesRestantes;
        uint256 prix;            // en wei, indicatif : regle directement au conducteur
        uint256 caution;         // en wei, a verser au contrat pour reserver
    }

    // --- ETAT ---

    // Sert aussi a numeroter les trajets : le premier a l'id 1
    uint256 public nbTrajets;

    // id du trajet => trajet
    mapping(uint256 => Trajet) trajets;

    // id du trajet => passager => statut de sa reservation
    mapping(uint256 => mapping(address => StatutReservation)) reservations;

    // --- EVENTS ---

    event TrajetPropose(uint256 indexed idTrajet, address indexed conducteur, uint256 dateDepart);
    event ReservationEffectuee(uint256 indexed idTrajet, address indexed passager, uint256 caution);
    event PresenceConfirmee(uint256 indexed idTrajet, address indexed passager, uint256 cautionRendue);
    event AbsenceConstatee(uint256 indexed idTrajet, address indexed passager, uint256 cautionGardee);

    // --- MODIFIERS ---

    modifier trajetExiste(uint256 _idTrajet) {
        require(_idTrajet > 0 && _idTrajet <= nbTrajets, "Trajet inexistant");
        _;
    }

    modifier seulementConducteur(uint256 _idTrajet) {
        require(msg.sender == trajets[_idTrajet].conducteur, "Seul le conducteur peut faire cette action");
        _;
    }

    // --- FONCTIONS ---

    /// @notice Propose un trajet. L'appelant en devient le conducteur.
    function proposerTrajet(
        string calldata _depart,
        string calldata _arrivee,
        uint256 _dateDepart,
        uint256 _places,
        uint256 _prix,
        uint256 _caution
    ) external {
        // Verifications
        require(bytes(_depart).length > 0, "Ville de depart manquante");
        require(bytes(_arrivee).length > 0, "Ville d'arrivee manquante");
        require(_dateDepart > block.timestamp, "La date de depart doit etre dans le futur");
        require(_places > 0, "Il faut au moins une place");
        require(_caution > 0, "La caution doit etre superieure a 0");

        // "storage" : on modifie directement le trajet enregistre, pas une copie
        nbTrajets++;
        Trajet storage trajet = trajets[nbTrajets];
        trajet.conducteur = msg.sender;
        trajet.depart = _depart;
        trajet.arrivee = _arrivee;
        trajet.dateDepart = _dateDepart;
        trajet.placesRestantes = _places;
        trajet.prix = _prix;
        trajet.caution = _caution;

        emit TrajetPropose(nbTrajets, msg.sender, _dateDepart);
    }

    // TODO : reserver(idTrajet) payable
    // TODO : confirmerPresence(idTrajet, passager) -> caution rendue au passager
    // TODO : constaterAbsence(idTrajet, passager) -> caution gardee

    // --- LECTURE ETAT ---

    /// @notice Renvoie toutes les informations d'un trajet.
    function getTrajet(uint256 _idTrajet) external view trajetExiste(_idTrajet) returns (Trajet memory) {
        return trajets[_idTrajet];
    }

    /// @notice Renvoie le statut de la reservation d'un passager sur un trajet.
    function getReservation(uint256 _idTrajet, address _passager)
        external
        view
        trajetExiste(_idTrajet)
        returns (StatutReservation)
    {
        return reservations[_idTrajet][_passager];
    }
}
